// SPDX-License-Identifier: GPL-2.0
/*
 * Thanatos: clear the Samsung usb_notify "first boot" USB host block.
 *
 * Samsung's prebuilt usb_notify_layer module starts with usb_sl = INIT_STATE (3).
 * In that state it blocks the USB host role: the role swap and the VBUS boost
 * happen, but dwc3/xhci never start, so OTG does nothing. Stock One UI writes
 * usb_sl from the lock-screen service. Custom ROMs never do.
 *
 * This waits for the usb_control device of the usb_notify class to appear, and
 * if its usb_sl attribute still reports the initial state it writes "0" (unlock)
 * through the driver's own store handler. Nothing is touched when something else
 * already set the state. The attribute is reached through the device list and
 * kernfs, so no file path, mount namespace or userspace helper is needed.
 *
 * Copyright (C) 2026 Hima
 */
#include <linux/device.h>
#include <linux/init.h>
#include <linux/kernfs.h>
#include <linux/kobject.h>
#include <linux/mm.h>
#include <linux/platform_device.h>
#include <linux/string.h>
#include <linux/workqueue.h>

/* private to drivers/base, but this file is built in */
extern struct kset *devices_kset;

#define TNOTIFY_DELAY	(2 * HZ)
#define TNOTIFY_TRIES	900	/* about 30 minutes, then give up */

static unsigned int tries;

static void tnotify_work_fn(struct work_struct *w);
static DECLARE_DELAYED_WORK(tnotify_work, tnotify_work_fn);

static struct device *tnotify_find(void)
{
	struct device *found = NULL;
	struct kobject *k;

	if (!devices_kset)
		return NULL;

	spin_lock(&devices_kset->list_lock);
	list_for_each_entry(k, &devices_kset->list, entry) {
		struct device *d;

		if (k->ktype != platform_bus.kobj.ktype)
			continue;
		if (strcmp(kobject_name(k), "usb_control"))
			continue;
		d = kobj_to_dev(k);
		if (!d->class || strcmp(d->class->name, "usb_notify"))
			continue;
		if (kobject_get_unless_zero(k))
			found = d;
		break;
	}
	spin_unlock(&devices_kset->list_lock);
	return found;
}

/* true: finished (unlocked, or nothing to do). false: try again later. */
static bool tnotify_unlock(struct device *d)
{
	struct device_attribute *da;
	struct kernfs_node *kn;
	bool done = false;
	char *buf;
	ssize_t n;

	if (!d->kobj.sd)
		return false;
	kn = kernfs_find_and_get(d->kobj.sd, "usb_sl");
	if (!kn)
		return false;

	da = container_of((struct attribute *)kn->priv, struct device_attribute, attr);
	if (!da->show || !da->store || !da->attr.name || strcmp(da->attr.name, "usb_sl"))
		goto out;

	buf = (char *)get_zeroed_page(GFP_KERNEL);
	if (!buf)
		goto out;

	n = da->show(d, da, buf);
	if (n > 0) {
		if (buf[0] == '3' || !strncmp(buf, "SKY_DEFAULT", 11)) {
			ssize_t r = da->store(d, da, "0\n", 2);

			n = da->show(d, da, buf);
			pr_info("thanatos: usb_notify host block cleared (store=%zd, usb_sl now %.1s)\n",
				r, n > 0 ? buf : "?");
		}
		done = true;
	}
	free_page((unsigned long)buf);
out:
	kernfs_put(kn);
	return done;
}

static void tnotify_work_fn(struct work_struct *w)
{
	struct device *d = tnotify_find();
	bool done = false;

	if (d) {
		done = tnotify_unlock(d);
		put_device(d);
	}
	if (!done && ++tries < TNOTIFY_TRIES)
		schedule_delayed_work(&tnotify_work, TNOTIFY_DELAY);
}

static int __init tnotify_init(void)
{
	schedule_delayed_work(&tnotify_work, 5 * HZ);
	return 0;
}
late_initcall(tnotify_init);
