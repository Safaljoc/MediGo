# MediGO v0.2.3

This package contains the Flutter Android app, the Express API, and MongoDB configuration for the MediGO final-year project prototype.

## Included
- Registration/login with hashed passwords and secure device token storage.
- Requester, verified driver and verified hospital accounts.
- Pickup GPS or manually entered coordinates with confirmation.
- One active requester incident; nearby offers for available verified drivers.
- Transactional exclusive acceptance plus unique active-driver index.
- Ordered accepted → arrived → transporting → completed status lifecycle.
- Foreground refresh every eight seconds, with manual or opt-in periodic GPS sharing during an active journey.
- Assigned-provider phone calls, external Google Maps links, plus an embedded OpenStreetMap view with a selectable pickup pin and live driver marker.
- Self-reported hospital beds/services, null versus zero beds, timestamps, stale-data label and explainable ranking.
- Account deletion for accounts without active requests.

## Not yet included
- FCM push notifications, delivery/retry handling and background driver location.
- Password recovery, email/phone verification and production provider onboarding.
- Ambulance profile/equipment management and operational reassignment/cancellation after acceptance.
- Hospital destination selection, arrival recording at chosen hospital, audit/retention policies and external account-deletion web page.
- Localization, offline/retry recovery, accessible UI review, full concurrency/API/device tests, store assets, privacy policy and deployment.

The remaining work is explicit so this baseline cannot be mistaken for the complete proposal implementation. Offers are polled, not pushed. The driver must set availability and provide a recent location to see nearby offers. During an assigned journey they can opt in to automatic GPS sharing on screen. No hospital availability or clinical suitability is guaranteed.

## 1. Install tools (Windows)
Install VS Code, Git, Python 3, Node.js 22 or newer, Flutter stable SDK (3.35.7 or newer), Android Studio (Android SDK and emulator), and Docker Desktop. VS Code is the editor; Android Studio supplies Android tooling. Install the VS Code Flutter extension (includes Dart).
Official Flutter guide: https://docs.flutter.dev/install/quick
Run `flutter doctor` and fix Android errors, then `flutter doctor --android-licenses`.
Enable virtualization for the emulator, or enable Developer options and USB debugging on an Android phone.

## 2. Open the project
Extract the ZIP. In VS Code choose File → Open Folder → medigo. Open Terminal → New Terminal. All following commands assume the project root unless noted. Keep the backend terminal running while using the app.

## 3. Start the API and local database with Docker

If you already ran v0.2, stop the old `npm.cmd start` process with **Ctrl+C** before starting the Docker API. Both use port 8080 by default. To use the same database and Android build, open the existing `medigo` folder and copy the contents of the new ZIP’s `medigo` folder into it. Keep your existing `backend/.env`, generated `mobile/android` folder and Docker volume.

On a fresh checkout, create the backend configuration from the project root:

```powershell
Copy-Item backend/.env.example backend/.env
node -p "require('crypto').randomBytes(32).toString('hex')"
```

Open `backend/.env` in VS Code and paste the generated value after `JWT_SECRET=`. Keep this file private. Start Docker Desktop and run from `medigo`:

```powershell
docker compose up -d --build --wait
docker compose ps
Invoke-RestMethod http://localhost:8080/health
```

You should see `status: ok`. Compose starts MongoDB, initializes the replica set if needed, and starts the Express API. The local Docker volume is reused when you start the same Compose project again.

## 4. Use online MongoDB Atlas and show clients

This project treats **clients** as demo directory records, stored in a `clients` collection. They are independent of MediGO login accounts in `users`. Approved driver and hospital accounts can view the directory. Use fictional client data.

1. In Atlas, create a cluster and a **database user** with read/write access to the `medigo` database. Add your internet connection’s public IP to the Atlas network access list. Copy the Node.js driver connection string from **Connect → Drivers**.
2. In the project root alongside `docker-compose.yml`, create a file named `.env`. Add `MEDIGO_MONGODB_URI=mongodb+srv://<user>:<encoded-password>@<cluster-host>/medigo?retryWrites=true&w=majority` using your real Atlas values. URL-encode any special characters in the database password. Keep `JWT_SECRET` in `backend/.env`. Neither secret goes into Flutter.
3. Recreate the API against Atlas. The `--no-deps` flag lets you start the API without requiring local MongoDB.

   ```powershell
   docker compose up -d --build --force-recreate --no-deps --wait api
   Invoke-RestMethod http://localhost:8080/health
   ```

4. Register a driver **while using Atlas**, then approve that account from the project root. Existing accounts in the local Docker database are stored separately.

   ```powershell
   docker compose exec api npm run approve -- driver@example.com
   ```

   Use the email you registered. If the app still displays a pending account or an expired session, log out and log in again.

5. In Atlas **Browse Collections**, open **medigo → clients → Insert Document**. Save:

   ```json
   { "name": "Demo Client", "reference": "CLIENT-001" }
   ```

6. On the approved driver's dashboard, tap **View clients**. Edit the document’s name in Atlas and tap the refresh icon in the Clients screen. The changed value should appear. If the list is empty, check the database name and collection spelling.

To try the same UI using local MongoDB, insert the demo record after starting both services:

```powershell
docker compose exec mongo mongosh medigo --eval "db.clients.insertOne({name:'Demo Client',reference:'CLIENT-001'})"
```

### Registration or port error

- If `/health` fails, run `docker compose ps` and `docker compose logs --tail 60 api`. First resolve any startup issue, such as port 8080 already in use or an Atlas connection error.
- If port 8080 is occupied, stop the process using it. Alternatively, set `MEDIGO_PORT=8081` in the root `.env`, recreate the API, and use port 8081 in **both** the health URL and Flutter's `API_URL`.
- If `/health` works on Windows but registration cannot connect from the emulator, open `http://10.0.2.2:8080/health` in the emulator browser. Use the same port as the Windows check. For the emulator build, keep `API_URL` on `10.0.2.2`.
- If the screen reports an invalid field or a duplicate email, correct that field or use the existing account to log in.

## 5. Run the Android app
Open a second terminal at the project root. For a fresh copy only, run `python scripts/prepare_android.py` if `mobile/android` is absent. Then:
```powershell
cd mobile
flutter pub get
flutter analyze
flutter devices
flutter run --dart-define=API_URL=http://10.0.2.2:8080
```
10.0.2.2 points from the Android emulator to your computer. On a real phone use your computer's LAN IP, e.g. `http://192.168.1.10:8080`; both devices must be on the same Wi-Fi. Allow Node through the private-network firewall only. Cleartext HTTP is enabled for debug builds only; production needs HTTPS.
The Android project uses the placeholder application ID `np.medigo.medigo`. Choose your final unique ID before publishing. External Maps links work without an API key.

### Maps and GPS

The embedded map uses `flutter_map` and OpenStreetMap tiles. It needs internet access for map tiles and no Maps API key. Attribution is visible on the map. Kathmandu is the initial map view before a point is chosen. A pin appears after you select a point or read your device location.

- On the emulator, open **Extended controls (…) → Location → Single points**, choose a location and press **Set location** before tapping **Use my GPS location** in MediGO. To test with your exact coordinates, supply your own longitude and latitude.
- On your Android phone, enable Location and allow MediGO to access it while in use. An emulator location fix is simulated. MediGO reads the location supplied by whichever Android device is running it.
- Tap the map to adjust the pickup or expand **Enter coordinates manually**. Confirm before submitting. For an existing test request, changes to GPS do not alter the already submitted pickup.

Official emulator guide: https://developer.android.com/studio/run/emulator-extended-controls

### In-app notifications

The **Updates** tab shows nearby request alerts for drivers and status alerts for requesters, including driver found, arrival, transport, completion, and cancellation. The dashboard displays a banner for new events and the tab shows an unread count. Events are deduplicated during the signed-in session. The existing eight-second foreground refresh supplies the updates. Android lock-screen and background push notifications require a separate push integration.

## 6. Try the complete included flow
1. Create a requester account.
2. On another emulator/phone create a driver account.
3. Verify that provider outside the app, then approve from backend terminal:
   `npm run approve -- driver@example.com`
4. Driver uses GPS (or enters known nearby coordinates), switches availability on and saves.
5. Requester confirms pickup and sends an emergency request.
6. Driver refreshes, accepts the offer, enables **Share live location** on the active request, then updates journey states. Sharing samples GPS periodically while MediGO is in the foreground and stops when the journey ends or the driver turns it off.
7. Requester refreshes to see status/timestamps, sees the latest ambulance marker on the embedded map, can open it in Google Maps and can call the assigned driver.
8. Create hospital account. After verifying the provider, approve with real location:
   `npm run approve -- staff@example.com "Hospital Name" 85.32 27.71`
   Replace example coordinates with verified hospital coordinates. This command creates the hospital record; it is operator-only, not an exposed API.
9. Hospital staff correct/confirm name, location, phone, beds and services. Requester/driver can rank hospitals near pickup.

Before acceptance, only pickup, landmark and relevant services are offered to nearby drivers. Requester contact and notes are available to the assigned driver. One active incident per requester is enforced. Requester cancellation is supported only before assignment. Completed drivers explicitly set availability on again.

## Hospital ranking
Distance uses straight-line Haversine kilometers, not driving time. Score = 50/(1+distanceKm) + 30×matched/requested services + 20 when fresh self-reported beds >0. If no service is requested, service score is zero. Stale threshold defaults to 60 minutes; stale or unknown beds receive no bed bonus. Reported services remain scored even when stale, clearly labelled. These weights are initial design choices requiring evaluation; they are not a clinical validation. No estimated arrival time is promised.

## MVC folder structure

| Responsibility | Files |
| --- | --- |
| App setup | `backend/src/server.js` connects to MongoDB and starts the server. `app.js` configures Express and mounts routers. |
| Routes | `backend/src/routes/` maps URLs and HTTP methods to controllers. |
| Controllers | `backend/src/controllers/` handles incoming requests and returns JSON. |
| Models | `backend/src/models/` defines the MongoDB document schema for each entity. |
| Assignment | `backend/src/services/assignment.js` keeps the driver acceptance transaction together. |
| Flutter views | `mobile/lib/screens/` groups account, requester, driver, journey, hospital and client views. `mobile/lib/widgets/` holds the reusable map. |
| Flutter services | `mobile/lib/services/` handles HTTP and device location. |

Trace the new feature: `clients_screen.dart` calls `GET /clients` → `routes/clients.js` checks the role → `controllers/clients.js` queries `models/client.js` → Flutter displays the returned rows.

## Verification performed
Backend unit and integration tests were run against a local MongoDB replica set. Dart formatting passed. The Docker services and Flutter app still need to be run on your laptop against your own Atlas cluster. Run the opt-in integration suite against a dedicated API and test database using `MEDIGO_TEST_API=yes`. Set `TEST_API_URL` if the dedicated API uses a different port. Set `TEST_MONGODB_URI` to the same dedicated database to enable the concurrent driver, tracking, and completion checks. On your Android device or emulator, test location permission refusal, pickup pin adjustment, driver location movement, and stopping GPS sharing after completion.

## Next implementation order
1. Get the API and two-role emergency flow running on devices.
2. Add meaningful integration tests including two drivers accepting simultaneously and one driver accepting two requests, permission/network failure and role access.
3. Separate the Flutter monolithic starting screen into feature screens/state controllers; build approved wireframes.
4. Add FCM notification delivery with retries.
5. Evaluate background tracking, connectivity loss and reconnect behavior on real devices.
6. Complete ambulance profiles, provider verification, hospital workflow and account recovery/deletion web flow.
7. Host API over HTTPS and MongoDB with authentication/backups; add retention policy, monitoring and security review.
8. Real-device pilot with participating providers; then Play closed testing and release.

## Play Store path
This is not ready to upload yet. The release checklist is in PLAY_STORE.md. Your Google developer account, identity verification, real hosting, store declarations and signing key cannot be supplied by generated code.
