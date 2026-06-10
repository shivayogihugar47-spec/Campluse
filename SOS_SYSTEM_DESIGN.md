# 🚨 CAMPULSE — SOS System Design Document

> **Version:** 2.0 · **Classification:** Internal Architecture · **App:** Citizen Safety Platform

---

## PART 1 — CURRENT SYSTEM: HOW SOS WORKS TODAY

### 1.1 · Trigger Entry Points

A citizen can trigger an SOS via **four pathways**:

| Method | Description |
|---|---|
| **Manual Hold** | Citizen holds the giant SOS button for ~2 seconds → countdown → dispatch |
| **Instant Type** | Citizen selects "Talk" or "Record Msg" type → hold → fires immediately (no countdown) |
| **Fall Detection** | Accelerometer detects sudden impact → auto-triggers with 15-second cancellation window |
| **Simulated SOS** | Admin/testing mode — picks coordinates on a map and fires a test alert |

---

### 1.2 · The Complete Current SOS Flow (Step-by-Step)

```
CITIZEN PRESSES SOS BUTTON
         │
         ▼
[HOLD PHASE — 2 seconds]
  ├─ Button turns red, ring fills up
  ├─ If type = "Record Msg" → Voice transcription starts
  └─ If released early → Cancelled, goes back to idle
         │
         ▼
[COUNTDOWN PHASE — 5 seconds (15s for fall detection)]
  ├─ Full-screen countdown overlay appears
  ├─ Citizen can still CANCEL during this window
  └─ If countdown completes → _triggerSOS() fires
         │
         ▼
[_triggerSOS() — The Core Dispatch Engine]
  │
  ├─ 1. STATE → "sending"
  │
  ├─ 2. LOCATION FETCH
  │       └─ Geolocator.getCurrentPosition()
  │           ├─ Success → use live GPS coords
  │           └─ Failure → fall back to last known position
  │
  ├─ 3. FIRESTORE INCIDENT CREATION
  │       └─ Creates document in /sos_incidents/{incidentId}
  │           Fields: citizenId, name, email, emergencyType,
  │                   status="active", location (GeoPoint),
  │                   createdAt, updatedAt
  │
  ├─ 4. SMART MUNICIPAL DISPATCH (Geospatial)
  │       ├─ Reads all docs from /security_locations
  │       ├─ Filters by responderType matching emergencyType:
  │       │     Medical  → "hospital"
  │       │     Fire     → "fire"
  │       │     default  → "police"
  │       ├─ Calculates Geolocator.distanceBetween() for each
  │       ├─ Selects CLOSEST matching responder
  │       └─ Calls assignResponder() → updates incident doc with
  │           assignedResponderId + status="responderAssigned"
  │
  ├─ 5. LIVE LOCATION TRACKING BEGINS
  │       └─ Streams GPS updates to /sos_tracking/{id}/locations
  │
  ├─ 6. STATE → "active"
  │       └─ UI auto-navigates to ActiveEmergencyScreen
  │
  └─ 7. OFFLINE FALLBACK (if Firestore fails)
          ├─ SMS Beacon sent via Telephony package (Android)
          │     Recipients: primaryHotline, backupHotline, patrolDesk
          │     Payload: Name, landmark snap, GPS, Google Maps link
          ├─ iOS fallback → url_launcher opens native SMS app
          ├─ Ultimate fallback → opens phone dialer to primaryHotline
          └─ Incident queued locally to /offline_sos_queue for retry
```

---

### 1.3 · Active Emergency Screen (Post-Trigger)

Once SOS is active, the citizen sees:

```
ActiveEmergencyScreen
  ├─ Live map showing citizen location (pulsing marker)
  ├─ Responder location tracking (real-time)
  ├─ Incident ID + Status badge
  ├─ Timer showing time elapsed since SOS trigger
  ├─ "I'm Safe" button → resolveIncident()
  └─ Emergency contacts quick-dial
```

---

### 1.4 · P2P Guardian Network (Parallel Path)

Alongside official dispatch, `GuardianNetworkService` runs a **peer-to-peer alert**:

```
/student_locations (online users)
         │
         ▼
Filter: updatedAt < 5 minutes ago (freshness check)
         │
         ▼
Sort by Euclidean distance to incident
         │
         ▼
Select top 1–2 nearest citizens
         │
         ▼
Write to incident doc:
  targetedGuardianIds: [uid1, uid2]
  p2pBroadcastActive: true
         │
         ▼
Nearby citizens receive a push notification
  └─ They can tap "I'll Help" → joinAsResponder()
      (Protected by Firestore Transaction to prevent race conditions)
```

---

### 1.5 · Incident Resolution

```
Citizen taps "I'm Safe"
         OR
Responder marks resolved
         │
         ▼
resolveIncident()
  ├─ Firestore: status = "resolved", resolvedAt = serverTimestamp
  ├─ Location tracking subscriptions cancelled
  └─ UI → EmergencyResolvedScreen
              └─ Post-incident resources shown:
                  Medical  → Health center booking, insurance claims
                  Accident → Counseling, legal aid, Title IX
                  default  → General counseling
```

---

### 1.6 · Admin / City Security Officer View

```
AdminTacticalMap
  ├─ All registered citizens shown as live dots
  ├─ Active SOS incidents shown with pulsing markers
  ├─ Can manually assign responders
  ├─ Can view incident history + resolve/close incidents
  └─ Heatmap of crowd density from /user_locations collection
```

---

### 1.7 · Identified Weaknesses in Current System

| # | Problem | Impact |
|---|---|---|
| 1 | **No push notification to 112** — app never calls actual emergency services | Critical |
| 2 | **Single-point Firestore dependency** — offline fallback is SMS, but it's device-limited | High |
| 3 | **No incident priority triage** — a fire and a "general SOS" are treated identically | High |
| 4 | **Responder has no app** — security officer sees Firestore but no guided response flow | High |
| 5 | **No ETA or route shown to citizen** — citizen has no feedback on when help arrives | Medium |
| 6 | **No multi-language support** — SMS messages are in English only | Medium |
| 7 | **Fall detection has false positives** — no secondary confirmation mechanism | Medium |
| 8 | **No escalation timer** — if responder doesn't acknowledge in N minutes, nothing happens | High |
| 9 | **Guardian P2P uses /incidents not /sos_incidents** — collection mismatch bug | High |
| 10 | **Post-incident screen references campus entities** — not updated for citizen context | Low |

---
---

## PART 2 — WORLD-CLASS PROPOSED SYSTEM DESIGN

> **Design Philosophy:** *Zero single point of failure. Every citizen SOS must reach a human within 60 seconds, regardless of internet connectivity, device state, or server availability.*

---

### 2.1 · High-Level Architecture Overview

```
┌─────────────────────────────────────────────────────────────────────────────┐
│                        CAMPULSE CITIZEN SAFETY PLATFORM                      │
├──────────────┬──────────────────────┬───────────────────────────────────────┤
│   CITIZEN    │   INTELLIGENCE LAYER  │         RESPONDER ECOSYSTEM           │
│   APP        │                       │                                       │
│  ┌────────┐  │  ┌──────────────────┐ │  ┌──────────┐  ┌────────────────┐   │
│  │ SOS    │──┼─▶│ Incident Router  │─┼─▶│ City 112 │  │ City Security  │   │
│  │ Button │  │  │  (AI Triage)     │ │  │  Portal  │  │ Officer App    │   │
│  └────────┘  │  └──────────────────┘ │  └──────────┘  └────────────────┘   │
│  ┌────────┐  │  ┌──────────────────┐ │  ┌──────────┐  ┌────────────────┐   │
│  │ Active │  │  │ Geo-Fence Engine │ │  │ Police   │  │ Peer Guardians │   │
│  │ Track  │  │  │ + Zone Risk Map  │ │  │ Control  │  │ Network        │   │
│  └────────┘  │  └──────────────────┘ │  └──────────┘  └────────────────┘   │
│  ┌────────┐  │  ┌──────────────────┐ │  ┌──────────┐                       │
│  │ Offline│  │  │ Multi-Channel    │ │  │ Fire/    │                       │
│  │ Queue  │  │  │ Alert Broadcast  │ │  │ Medical  │                       │
│  └────────┘  │  └──────────────────┘ │  └──────────┘                       │
└──────────────┴──────────────────────┴───────────────────────────────────────┘
```

---

### 2.2 · World-Class SOS Flow (Full Lifecycle)

#### PHASE 0 — Pre-Trigger Intelligence (Always Running)

```
Background daemon (every 30 seconds):
  ├─ Uploads citizen GPS to /user_locations/{uid}
  ├─ Downloads local Zone Risk Score (0.0 – 1.0)
  │     Derived from: time of day + recent incidents in area
  │     Shown as: ambient color on SOS button (green → amber → red)
  └─ Syncs emergency contacts to local encrypted store
         (used for offline SMS if needed)
```

---

#### PHASE 1 — Trigger

```
CITIZEN PRESSES SOS BUTTON
         │
         ├─── [AUTO] Fall Detection (Accelerometer + Gyroscope fusion)
         │         └─ ML model on-device: distinguishes fall from pocket drop
         │             → Requires 2/3 sensors to agree before triggering
         │             → 15-second cancellation window with haptic feedback
         │
         └─── [MANUAL] Hold 1.5s → Countdown 5s → Dispatch
                   └─ Silent Mode option: no sound/vibration (abuse/panic situations)
```

---

#### PHASE 2 — Triage & Classification (< 2 seconds)

```
SOS Triggered
      │
      ▼
AI TRIAGE ENGINE (on Firebase Function)
  ├─ Input signals:
  │     • Emergency type selected by citizen
  │     • Zone Risk Score at citizen's location
  │     • Time of day + historical incident pattern
  │     • Fall vs. manual trigger (sensor signal)
  │     • Any voice transcription text (NLP keywords)
  │
  ├─ Output: Incident Priority Level
  │     P1 (CRITICAL)  → Immediate police/ambulance dispatch + 112 webhook
  │     P2 (HIGH)      → Dispatch + supervisor alert
  │     P3 (MEDIUM)    → Dispatch only
  │     P4 (LOW)       → Citizen self-reported, monitoring only
  │
  └─ Writes to Firestore:
        /sos_incidents/{id}/priority: "P1"
        /sos_incidents/{id}/triageScore: 0.92
        /sos_incidents/{id}/classifiedType: "assault"
```

---

#### PHASE 3 — Multi-Channel Parallel Dispatch (< 5 seconds)

```
Incident Created + Classified
            │
     ┌──────┼─────────────────────────────┐
     │      │                             │
     ▼      ▼                             ▼
CHANNEL A  CHANNEL B               CHANNEL C
Official   P2P Guardian             SMS/Voice Fallback
Dispatch   Network                  (Offline-safe)
     │      │                             │
     ▼      ▼                             ▼

A. OFFICIAL DISPATCH:
   ├─ Webhook → City 112 API (if integration exists)
   ├─ Nearest security officer notified via FCM push
   ├─ Security officer app shows: map, citizen photo, priority
   └─ Officer must ACK within 60 seconds or auto-escalate

B. P2P GUARDIAN NETWORK:
   ├─ Query /user_locations (fresh < 3 min, status=online)
   ├─ Select top 3 nearest citizens (within 300m)
   ├─ Send FCM push: "Someone nearby needs help"
   └─ If guardian accepts → Firestore Transaction locks responder slot

C. SMS/VOICE FALLBACK (fires simultaneously for P1/P2):
   ├─ SMS to citizen's pre-saved emergency contacts
   │     "🚨 [Name] triggered SOS at [location] — [Google Maps link]"
   ├─ SMS to city dispatch hotline (112 / local emergency)
   └─ If device offline: local queue + retry when connectivity restored
```

---

#### PHASE 4 — Responder Acknowledgement & Routing (< 60 seconds)

```
Security Officer receives push notification
            │
            ▼
Officer App shows:
  ├─ Citizen name, photo, priority badge
  ├─ Live map with citizen's pulsing marker
  ├─ Optimised route (via Google Maps / OpenRouteService)
  ├─ ETA countdown shown to CITIZEN as well ("Help is 3 min away")
  ├─ One-tap: [ACKNOWLEDGE] [ESCALATE] [MARK SAFE]
  └─ Timer: if no ACK in 60s → auto-escalate to next officer

ESCALATION LADDER:
  60s  → Nearest available officer notified
  90s  → Supervisor / duty officer notified
  120s → All online officers + city control room notified
  180s → SMS/call to citizen's emergency contacts
```

---

#### PHASE 5 — Active Emergency (Bidirectional Tracking)

```
Citizen ◄────────────────────────────────────► Responder
  │                                                 │
  │  Citizen sees:                    Responder sees:│
  ├─ Pulsing "Help is coming" screen  ├─ Citizen live location
  ├─ Responder avatar on map          ├─ Citizen's route history
  ├─ ETA ticker (live)                ├─ Incident details + type
  ├─ In-app walkie-talkie button      ├─ Priority badge
  ├─ "I'm Safe" cancel button         ├─ One-tap resolve
  └─ Emergency contacts quick-dial   └─ Notes/photo upload

Both sides stream GPS to:
  /sos_tracking/{incidentId}/citizen_locations
  /sos_tracking/{incidentId}/responder_locations
```

---

#### PHASE 6 — Resolution & Post-Incident

```
Resolution triggered by:
  Citizen: "I'm Safe" button
  Responder: "Resolved" in officer app
  Admin: Manual close from tactical dashboard
  Auto: No GPS movement for 10 min + incident age > 30 min (soft close)
            │
            ▼
POST-INCIDENT PIPELINE:
  ├─ Status → "resolved", resolvedAt = serverTimestamp
  ├─ Response time calculated + stored for city analytics
  ├─ Citizen receives:
  │     • Resolution notification
  │     • Post-incident care resources (contextual)
  │     • Anonymous feedback form (1–5 stars + notes)
  ├─ Responder receives:
  │     • Incident summary
  │     • Performance score (response time, resolution rating)
  └─ Analytics pipeline:
        • Incident heatmap updated
        • Zone risk score recalculated
        • Monthly report generated for city security authority
```

---

### 2.3 · Resilience & Offline Strategy

```
CONNECTIVITY TIER MODEL:

TIER 1 — Full Online (4G/5G/WiFi)
  └─ Full Firestore realtime + FCM push + live map tracking

TIER 2 — Degraded (2G/Edge/Slow)
  └─ Compressed beacon packet sent (< 1KB)
      Polling instead of realtime streams
      Cached map tiles used

TIER 3 — No Internet (Offline)
  └─ PRIMARY:   Background SMS beacon (Telephony API)
  └─ SECONDARY: url_launcher SMS fallback
  └─ TERTIARY:  Open phone dialer to 112
  └─ LOCAL:     Incident stored in encrypted local DB (Hive/Isar)
                Retried automatically on reconnection (exponential backoff)
                Queue visible to citizen: "Your SOS is queued. Tap to retry."

TIER 4 — Device Compromise (phone dying)
  └─ Low battery (<15%) triggers auto-SMS to emergency contacts
      "My phone is dying. Last known location: [link]"
```

---

### 2.4 · Data Architecture (Firestore Collections)

```
/sos_incidents/{incidentId}
  ├─ citizenId, citizenName, citizenPhoto, citizenPhone
  ├─ emergencyType, priority (P1–P4), triageScore
  ├─ status: idle|sending|countdown|active|responderAssigned|resolved|cancelled
  ├─ location: GeoPoint
  ├─ assignedResponderId, responderName, responderPhoto
  ├─ isPeerResponder: bool
  ├─ acknowledgedAt, resolvedAt, createdAt, updatedAt
  ├─ responseDurationMs: int
  ├─ feedbackRating: int (1-5)
  └─ offlineBeaconSent: bool

/sos_tracking/{incidentId}/citizen_locations/{auto}
  └─ latitude, longitude, speed, accuracy, timestamp

/sos_tracking/{incidentId}/responder_locations/{auto}
  └─ latitude, longitude, speed, eta, timestamp

/user_locations/{uid}
  └─ location: GeoPoint, status: online|offline, updatedAt

/security_locations/{officerId}
  └─ location: GeoPoint, responderType, status, updatedAt

/zone_risk_scores/{zoneId}
  └─ score: double, incidentCount: int, lastUpdated

/city_analytics/{month}
  └─ totalIncidents, avgResponseTime, resolvedCount, p1Count
```

---

### 2.5 · Technology Stack (Proposed)

| Layer | Current | Proposed |
|---|---|---|
| **Realtime DB** | Firestore streams | Firestore + Firebase RTDB for ultra-low latency tracking |
| **Notifications** | FCM (assumed) | FCM + APNs + fallback SMS (Twilio/MSG91) |
| **Offline Queue** | SharedPreferences JSON | Hive/Isar encrypted local DB with retry scheduler |
| **AI Triage** | None | Firebase Function (Node.js) with rule-based + simple NLP |
| **Routing** | None | OpenRouteService API (free, self-hostable) |
| **Emergency Integration** | None | City 112 webhook via REST API |
| **Voice** | Basic transcription | Whisper API or on-device speech-to-text |
| **Analytics** | None | Firebase Analytics + BigQuery export |

---

### 2.6 · Security & Privacy

```
Data Protection:
  ├─ All GPS data deleted 30 days after resolution
  ├─ Citizen photo never stored in incident (reference only via UID)
  ├─ P2P alerts show only first name + approximate distance (never exact location)
  ├─ Officer can only see citizen details during an ACTIVE incident assigned to them
  └─ All Firestore access controlled via Security Rules + custom claims

Authentication:
  ├─ Citizens: Email/Phone OTP (Firebase Auth)
  ├─ Officers: Email + PIN (Firebase Auth + custom claim: "officer")
  └─ Admins: Email + TOTP 2FA (Firebase Auth + custom claim: "admin")
```

---

### 2.7 · Key Performance Targets (SLOs)

| Metric | Target |
|---|---|
| Time from SOS trigger → Firestore write | < 2 seconds |
| Time from Firestore write → officer notification | < 3 seconds |
| Officer must acknowledge | < 60 seconds |
| Full P2P guardian alert broadcast | < 5 seconds |
| Offline SMS beacon delivery | < 10 seconds |
| Incident resolved → analytics updated | < 30 seconds |
| System uptime | 99.95% |

---

### 2.8 · Implementation Roadmap

| Phase | Feature | Priority |
|---|---|---|
| **Phase 1** (Now) | Fix collection mismatch bug (P2P uses wrong collection) | 🔴 Critical |
| **Phase 1** (Now) | Add escalation timer (60s → auto-escalate) | 🔴 Critical |
| **Phase 1** (Now) | Show ETA to citizen on ActiveEmergencyScreen | 🔴 Critical |
| **Phase 2** (Month 1) | Officer mobile app (guided response flow) | 🟠 High |
| **Phase 2** (Month 1) | Replace SharedPreferences offline queue with Hive | 🟠 High |
| **Phase 2** (Month 1) | AI triage scoring (Firebase Function) | 🟠 High |
| **Phase 3** (Month 2) | 112 webhook integration | 🟡 Medium |
| **Phase 3** (Month 2) | Analytics dashboard for city authority | 🟡 Medium |
| **Phase 3** (Month 2) | Zone risk score map (ambient button coloring) | 🟡 Medium |
| **Phase 4** (Month 3) | Low battery SOS auto-beacon | 🟢 Low |
| **Phase 4** (Month 3) | Post-incident feedback pipeline | 🟢 Low |
| **Phase 4** (Month 3) | BigQuery analytics export | 🟢 Low |

---

> **Document prepared for:** Campulse Citizen Safety Platform  
> **Scope:** SOS trigger flow, dispatch, tracking, resolution, and next-generation architecture  
> **Author:** Campulse Engineering Team  
