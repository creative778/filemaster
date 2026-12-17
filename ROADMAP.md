# FileMaster roadmap

## Milestone 1 — usable foundation
- [x] Responsive premium dashboard and light/dark theme
- [x] Local image optimization to WebP
- [x] Merge multiple PDFs locally
- [x] Text statistics and whitespace cleanup
- [x] QR code generation
- [x] ZIP archive creation
- [x] PWA shell and privacy disclosure
- [ ] Run dependency install, TypeScript check and production build
- [ ] Cross-browser/device QA and accessibility pass

## Milestone 2 — deeper utility
- [ ] Image resize presets, format conversion and before/after size report
- [ ] PDF split, rotate, reorder and page extraction
- [ ] ZIP extraction with safe path validation
- [ ] OCR and document scan flow (lazy-loaded, optional)
- [ ] Offline capability audit and storage controls

## Milestone 3 — Android
- [ ] Capacitor Android project and native file picker/share integration
- [ ] Back button, status bar, safe-area and keyboard QA
- [ ] AdMob native integration only after policy and consent review
- [ ] UMP consent flow, test ad IDs, frequency caps and ad-free error states
- [ ] Release signing, privacy/data safety disclosures and Play Store assets

## Monetization principles
- Never place ads beside controls in a way that causes accidental taps.
- Never gate file export behind ad clicks or force users to watch an ad.
- Use test ads until the app is approved and production configuration is verified.
- Keep web and extension experiences useful without intrusive advertising.
- Revenue depends on real users, geography, fill rate and policy compliance; it is not guaranteed.

## Security and privacy
- Validate MIME type and file extension; treat file names as untrusted.
- Keep processing client-side unless a feature explicitly explains otherwise.
- Avoid logging file contents or personal data.
- Add size limits and clear errors for memory-heavy operations.
- Audit dependencies and update them regularly.
