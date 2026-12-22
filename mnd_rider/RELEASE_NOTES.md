# Release Notes — BRUM Rider App

## 2026-12-13 — 1.0.12 (13)

### New Features
- **QR payment for rides:** Show the BRUM QR to the customer after a ride and send the reference or slip for checking. Your share goes to your wallet once BRUM confirms it.
- **BRUM bank details:** Shown when you hand over cash or pay for a plan by bank transfer.
- **Start PIN:** Ask the customer for the 4-digit PIN in their app to start a ride.
- **Confirm the payment to finish:** After a ride, confirm cash or a QR payment before taking new jobs. If the customer does not pay, report it to BRUM.
- **App updates:** When a new version is on Google Play, update it to keep using the app.
- **Owed limits:** See the BRUM fee limit and the shop money limit separately.

---

## 2026-12-09 — 1.0.10 (11)

### New Features
- **Send feedback:** Report a problem or suggest an idea from Driver Hub, by WhatsApp or email.

---

## 2026-11-23 — 1.0.7 (8)

### New Features & Enhancements
- **Motorbike & Three-Wheeler Expressway Avoidance:** External Google Maps navigation now automatically activates two-wheeler navigation mode and enforces `avoid=highways,tolls` for bikes and three-wheelers, preventing accidental routing onto expressways.
- **Accurate Navigation Coordinates:** Google Maps navigation intents now prioritize exact latitude/longitude coordinates over place name queries for pinpoint pickup and drop-off navigation.
- **Cash Payment Confirmation Recovery:** Added late cash payment collection confirmation directly from trip details/history for trips completed while offline or when the payment dialog was missed.
- **Smart Geofencing:** Refined incoming ride request dispatch geofencing to a 12km local radius for fast pickup response and balanced rider allocation.

### Improvements & Fixes
- **Fair Driving Distance Calculation:** Enhanced driving route distance estimation to prevent undercounting circuitous road routes compared to straight-line distance.
- **Drop-off Tolerance:** Adjusted drop-off proximity threshold to allow flexible ride completion when stopping at closed gates, narrow streets, or pickup zones.
- **Stability & Performance:** Upgraded tracking lifecycle, reduced battery consumption during idle online state, and updated ProGuard/R8 optimizations.

---

## 2026-11-12 — 1.0.6 (7)

### New Features
- **Rider Subscription Plans:** Introduced rider subscription plans and passes with countdown timer, plan purchase, active status banners, and commission benefits.
- **Enhanced Live Trip Navigation:** Improved live route rendering and turn-by-turn polyline directions with native Google Maps API key bridging.
- **Wallet & Cash Handover Updates:** Real-time push updates for wallet balances, cash-in-hand hold statuses, and deposit verifications.

### Improvements & Fixes
- **Dashboard & Order Badges:** Real-time indicator badges for emergency and scheduled orders across dashboard and job offers.
- **Profile & Storage:** Optimized rider document and avatar uploads with smoother cache updates.
- **Performance & Stability:** Improved foreground tracking lifecycle and reduced overhead during idle online state.

---

## 2026-09-24 — 1.0.5 (6)

### Fixes
- Fixed rider registration not completing after OTP verification
- New registrations now reach admin for approval

### Improvements
- Faster registration submit — photos now upload together
