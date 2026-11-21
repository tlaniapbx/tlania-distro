# GUI browser crawl: issabel-runtime-pbx-1

base: https://127.0.0.1:28543
started: 2026-11-18T05:54:09.850Z
finished: 2026-11-18T05:58:50.726Z
pages: 83  PASS: 80  FAIL: 3

## Library versions seen (frames included)
- jquery=1.11.2 ui=1.11.4 bootstrap=pre-3.1 (no VERSION) validate=present migrate=present: 83 page(s)
- jquery=3.6.0 ui=null bootstrap=null validate=null migrate=3.4.0: 2 page(s)
- jquery=null ui=null bootstrap=null validate=null migrate=null: 2 page(s)

## Distinct errors (grouped)
- [2] console: Failed to load resource: the server responded with a status of 404 (Not Found) @ /modules/cdrreport/lang/datatables.en.json:0
    pages: cdrreport, reports
- [2] request: 404 xhr /modules/cdrreport/lang/datatables.en.json
    pages: cdrreport, reports
- [1] console: Failed to load resource: the server responded with a status of 404 (Not Found) @ /modules/monitoring/lang/datatables.en.json:0
    pages: monitoring
- [1] request: 404 xhr /modules/monitoring/lang/datatables.en.json
    pages: monitoring

## Per page
### PASS system (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS agenda (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: 1 jQuery UI dialog(s) initialised; edit-link: none
### PASS email_admin (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS pbxconfig (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### FAIL reports (module, HTTP 200)
- console.error [load] Failed to load resource: the server responded with a status of 404 (Not Found) /modules/cdrreport/lang/datatables.en.json:0
- request [load] 404 xhr /modules/cdrreport/lang/datatables.en.json
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS extras (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS my_extension (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS security (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: skipped (locator.click: Timeout 3000ms exceeded.); datepicker: none; dialog: none; edit-link: none
### PASS calendar (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: 1 jQuery UI dialog(s) initialised; edit-link: none
### PASS address_book (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS billing_rates (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS billing_report (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS dest_distribution (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: input found, popup not visible; dialog: none; edit-link: none
### PASS billing_setup (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS email_domains (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS email_accounts (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS email_relay (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS antispam (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS remote_smtp (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS email_list (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS email_stats (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS vacations (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: input found, popup not visible; dialog: none; edit-link: none
### PASS extensions_batch (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS qr_batch (module, HTTP 200)
- 1 console warning(s): A <select> tag was parsed within another <select> tag and was converted into </select>. Please add the missing </select>
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS meet (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS sec_fb_admin (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS sec_fb_banned (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS myex_config (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS network_parameters (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: followed ?menu=network&action=editInterfase&id=eth0
### PASS dhcp_server (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS dhcp_clientlist (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS dhcp_by_mac (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS ping (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS pbxadmin (framed, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS control_panel (module, HTTP 200)
- 1 console warning(s): You are running a production build of Ember on localhost and won't receive detailed error messages. If you want full err
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS voicemail (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### FAIL monitoring (module, HTTP 200)
- console.error [load] Failed to load resource: the server responded with a status of 404 (Not Found) /modules/monitoring/lang/datatables.en.json:0
- request [load] 404 xhr /modules/monitoring/lang/datatables.en.json
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS endpoints (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS conference (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS tools (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS endpoint_configurator (module, HTTP 200)
- 1 console warning(s): You are running a production build of Ember on localhost and won't receive detailed error messages. If you want full err
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS language (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS time_config (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: opened; dialog: none; edit-link: none
### PASS themes_system (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS currency (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### FAIL cdrreport (module, HTTP 200)
- console.error [load] Failed to load resource: the server responded with a status of 404 (Not Found) /modules/cdrreport/lang/datatables.en.json:0
- request [load] 404 xhr /modules/cdrreport/lang/datatables.en.json
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS channelusage (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS billing (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS asterisk_log (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS graphic_report (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: input found, popup not visible; dialog: none; edit-link: none
### PASS summary_by_extension (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS missed_calls (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS sec_rules (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: skipped (locator.click: Timeout 3000ms exceeded.); datepicker: none; dialog: none; edit-link: none
### PASS sec_ports (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS sec_portknock_if (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS sec_portknock_users (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS sec_whitelist (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS sec_geoip_key (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS sec_geoip_map (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS sec_firewall (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: skipped (locator.click: Timeout 3000ms exceeded.); datepicker: none; dialog: none; edit-link: none
### PASS fail2ban (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS sec_accessaudit (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS sec_weak_keys (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS sec_advanced_settings (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS sec_letsencrypt (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS dashboard (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS applet_admin (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS sysdash (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS network (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: followed ?menu=network&action=editInterfase&id=eth0
### PASS usermgr (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: followed ?menu=userlist&action=edit&id_user=1
### PASS shutdown (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS hardware_detector (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS backup_restore (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS betachannel (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS storage (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS preferences (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS asterisk_cli (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS file_editor (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: followed ?menu=file_editor&action=edit&file=asterisk.conf&search=
### PASS festival (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS recordings (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS userlist (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: followed ?menu=userlist&action=edit&id_user=1
### PASS grouplist (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
### PASS group_permission (module, HTTP 200)
- interactions: sidebar-collapse: toggled twice; sidebar-submenu: opened; dropdown: clicked; datepicker: none; dialog: none; edit-link: none
