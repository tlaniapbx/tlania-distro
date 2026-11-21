# Phase 12 — After 1.0 (tracked, not part of the 1.0 acceptance)
Index: [../tlania-distro.md](../tlania-distro.md) · Each item becomes its own ODD feature document when started.

### T12.1 DAHDI for Tlania 1.1
Specs: D13 · Risk: items 2, 5
- [ ] Repo `tlania-dahdi`: dahdi-linux (master snapshot, or 3.4.0 + the 8-patch series in `assets/dahdi-3.4.0-modern-kernels/`) as kmod built per EL10 kernel; dahdi-tools; libpri
- [ ] `tlania-asterisk-dahdi` subpackage (chan_dahdi, res_timing_dahdi) without changing the base package
- [ ] Secure Boot: own MOK key, signed modules, enrollment guide
- [ ] Tests: dynamic local spans (`dynamic=loc`) as in `12-pruebas-modulos.md:394`; real card when hardware exists
- [ ] Rebuild automation on every AlmaLinux kernel update

### T12.2 Operator panel front end
- [ ] Replace jQuery 1.8.3 / Ember 1.5.1 (panel-el10 P0)

### T12.3 Asterisk maintenance
- [ ] 24.x point releases: rebuild, battery, publish to testing → stable
- [ ] Asterisk 22 line only on customer demand (EOL 2029-10-16; 24 EOL 2031-10-15)

### T12.4 AlmaLinux minor releases (about every 6 months; 10.3 = 2026-11-16)
- [ ] Rebuild ISO on the new minor; re-check lorax/grub layout and kickstart; rerun T9.8 and the VM battery; Tlania 1.x release

### T12.5 Migration from Issabel 5 on Rocky 8
- [ ] Lab with a real Issabel 5 install; backup → restore on Tlania; chan_sip → PJSIP conversion at scale; document

### T12.6 Out-of-scope components
- [ ] callcenter port (archived upstream, PHP4 constructors, dialer daemon)
- [ ] ai_assistant modernization and packaging for Tlania
- [ ] Outbound mail to the Internet and Digium phone tests (lab-blocked)

### T12.7 Project infrastructure
- [ ] Own domain and mirror if adoption requires it; website; translations of the manual
