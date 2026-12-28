// muxOS: keep Firefox light on small machines. Defaults only; users can still change them in about:config.
pref("dom.ipc.processCount", 2);
pref("dom.ipc.processPrelaunch.enabled", false);
pref("browser.tabs.unloadOnLowMemory", true);
pref("browser.sessionstore.interval", 60000);
pref("browser.cache.disk.enable", false);
pref("browser.cache.memory.capacity", 65536);
pref("browser.cache.memory.max_entry_size", 4096);
pref("browser.startup.preXulSkeletonUI", false);
pref("image.mem.decode_bytes_at_a_time", 32768);
pref("gfx.canvas.accelerated", false);
