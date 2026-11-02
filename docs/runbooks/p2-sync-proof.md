# P2 sync proof: real devices

This is the owner's script for exit criteria E6 (scripted conflict test on three real devices, nothing lost) and E7 (seven days with nothing diverging). Everything an agent can prove without devices is already proven in the simulator (`packages/tf_sync/test`, `packages/tf_data/test/sync`). What remains is what only real hardware shows: the Windows firewall, Wi-Fi behaviour, the Android build, and a person using the app.

Devices: **A** and **B** are the two Windows PCs, **C** is the Android phone. Use the sideloaded APK and the MSIX build of the same commit on all three.

## 0. Before you start

1. Install the same build on all three devices.
2. Put all three on one Wi-Fi network (the router must not isolate clients; guest networks usually do).
3. Optional, PC to PC only: create one folder in Syncthing (or any shared folder) that both PCs see. The phone cannot use a folder in this phase; it uses the same network.

## 1. Pair the devices

Do this once. The pairing code is a secret: anyone who has it can read your synced data.

1. On **A**: Settings > Sync. Name the device ("Desk PC"). Choose **Same Wi-Fi** (or **Shared folder** and pick the folder). Choose **Start a new group**. Write down the pairing code (press Show, then Copy).
2. On **B**: Settings > Sync. Name it ("Laptop"). Choose the same way of syncing. Choose **Join with a code** and paste the code.
3. On **C** (phone): Settings > Sync. Name it ("Phone"). Choose **Same Wi-Fi**, **Join with a code**, paste the code.
4. Windows asks whether to allow TaskFlow through the firewall the first time Same Wi-Fi starts: choose **Private networks**. If you missed the prompt: Windows Security > Firewall > Allow an app, tick TaskFlow for Private.
5. On each device press **Sync now**. Within a minute each device lists the other two under Devices. If the phone does not find the PCs, use **Add a device by address** with the PC's address shown on its Sync screen (for example `192.168.1.20:47601`).

Pass: all three show two other devices, "Up to date", and no "Needs a look" items.

## 2. Scripted conflict test (E6)

Run the scenarios below one at a time. Between scenarios press Sync now on all three so they start from the same state. Use the app's own words; the steps name the buttons.

### Steps common to every scenario

1. On A and B only: turn on airplane mode (or turn Wi-Fi off). Keep C online.
2. Do the "While A and B are offline" steps, in order, at least 10 seconds apart.
3. Turn A and B back online.
4. On every device open Settings > Sync, press Sync now and wait for "Up to date". Do it a second time on every device.
5. Check the expected result on every device.

### The scenarios

#### Scenario 1: Different fields of one task (`title-vs-due`)

Two devices edit different fields of the same task; neither edit may be lost.

Set-up, all devices online:

- A: Create a task titled "Pay rent" with a due date of the 1st. Press Sync now.
- B: Press Sync now. "Pay rent" appears.
- C: Press Sync now. "Pay rent" appears.

While A and B are offline:

- A: Change the title to "Pay rent (October)".
- B: Change the due date to the 5th.

Expected on A, B and C:

- Title is "Pay rent (October)".
- Due date is the 5th.

#### Scenario 2: Notes edited on two devices (`notes-vs-notes`)

Long text is the one place two edits cannot be merged; the later edit shows and the other stays recoverable.

Set-up, all devices online:

- A: Create a task titled "Trip plan" with the note "Book flights". Press Sync now.
- B: Press Sync now. "Trip plan" appears.
- C: Press Sync now. "Trip plan" appears.

While A and B are offline:

- A: Change the note to "Book flights and hotel".
- B: Wait 10 seconds, then change the note to "Book flights and train".

Expected on A, B and C:

- The note is "Book flights and train" (B saved last).
- Settings > Sync > Needs a look lists "Book flights and hotel" as a replaced version, on A and on B.

#### Scenario 3: Edit against delete (`edit-vs-delete`)

A delete wins over a concurrent edit; the task does not come back.

Set-up, all devices online:

- A: Create a task titled "Old report". Press Sync now.
- B: Press Sync now. "Old report" appears.
- C: Press Sync now. "Old report" appears.

While A and B are offline:

- A: Delete the task "Old report".
- B: Wait 10 seconds, then rename it to "Old report v2".

Expected on A, B and C:

- The task is deleted on all three devices; it is in no list.

#### Scenario 4: The same tag created twice (`same-tag`)

Two devices create a tag with the same name while apart; the group must end with one tag, not two.

Set-up, all devices online:

- All: Check that no tag named "urgent" exists.

While A and B are offline:

- A: Create a tag named "urgent".
- B: Create a tag named "urgent".

Expected on A, B and C:

- Exactly one tag named "urgent" is listed on each device.


### Compare the three devices

After the last scenario, and again at the end of every day of the soak:

1. On each device: Settings > Sync > **Copy comparison data**. Save the text into a file named after the device (`a.json`, `b.json`, `c.json`); send the phone's text to the PC by any means.
2. On a PC with the repository: `cd packages/tf_sync && dart run bin/conflict_script.dart verify a.json b.json c.json`.
3. `MATCH` means all three show identical data. `MISMATCH` lists the tables whose live row counts differ. Do not edit anything; write down the time and what each device shows, then see section 4.

You can also read the check the app makes by itself each day: Settings > Sync > Health shows "Last daily check: N of M devices matched".

## 3. Seven-day soak (E7)

Use the app normally on all three devices for seven days with sync on. Each evening:

1. Press Sync now on every device you used.
2. Run "Compare the three devices" above.
3. Fill one line in the table below (copy it into `docs/handoff/P2-soak-log.md`).

| Day | Date | A synced | B synced | C synced | Verify | Needs a look (A/B/C) | Notes |
|---|---|---|---|---|---|---|---|
| 1 | | | | | MATCH / MISMATCH | | |

Pass: seven MATCH lines, no task you created or edited is missing or reverted, "Needs a look" only ever lists replaced note versions you understand, and nothing was in "Clock problem".

Things to do on purpose during the week: edit the same task's notes on two devices; delete a project on one device while editing a task in it on another; leave the phone off for two days then open it; change the phone's clock a few minutes (not a day) and back.

## 4. If something fails

- Read Settings > Sync > Needs a look on the failing device. Each item says in plain words what happened.
- A device that stays "Waiting for update" runs an older build than another device: update it.
- "Clock problem": a device's clock is more than a day off. Fix the date and time, then press Sync now; nothing is lost while it waits.
- Do not press Turn off or Forget on a device to "fix" a mismatch before saving the comparison data of all three; those actions remove information.
- Report: the three comparison files, the Needs a look text from each device, the build number (Settings > About) and what you did in the last five minutes before the problem.

## 5. What this does not prove

Syncing while the app is closed (there is no background sync in this phase: each device syncs only while open), syncing away from home, large databases (thousands of tasks), or a device offline for more than 83 days. The last is covered by the simulator, not by this script.
