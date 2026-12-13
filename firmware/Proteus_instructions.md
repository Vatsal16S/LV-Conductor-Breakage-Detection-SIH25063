Proteus Project: Line Break Detection at a Node
Files included:
 - line_break_detector.ino  (Arduino sketch)
 - Proteus_instructions.md  (this file)

Goal:
 Detect whether an electrical line (AC or DC presence) at a node is broken (open). The Proteus simulation uses isolation (optocoupler) to safely sense the presence of voltage on the line and an Arduino (ATmega328P/Arduino UNO) to read the isolated signal and alarm when the line is absent for a threshold time.

Safety note:
 DO NOT connect Arduino pins directly to mains or high voltage. Always use an isolator (optocoupler, transformer) and proper resistors. This simulation models isolation — you are responsible for real-world safety.

Suggested Proteus components (common names):
 - Arduino UNO (or ATmega328P DIP + crystal + caps)
 - AC Voltage Source (SINE) or DC Source (as per line)
 - Step-down Transformer (optional, for simulation realism)
 - Bridge Rectifier (BRIDGE)
 - Voltage Divider resistors
 - Optocoupler (e.g., 4N35) OR an optoisolator component
 - LED (status) + resistor
 - Buzzer (or active buzzer)
 - 10k pull-down resistor (or use INPUT_PULLUP logic)
 - Decoupling caps, ground, VCC, etc.
 - Virtual Terminal (optional) for serial monitor in Proteus

High-level sensing circuit (two safe options):

Option A — Optocoupler (recommended)
 1. From the monitored line, through a series resistor and a diode/rectifier (if AC), drive the LED side of an optocoupler (4N35).
 2. Connect optocoupler transistor side to Arduino digital input: collector to VCC through pull-up, emitter to GND, or use open-collector style. Example: 4N35 collector -> Arduino 5V via 10k pull-up, emitter -> GND, transistor output -> digital pin (reads HIGH when line present).
 3. When line is present the optocoupler LED lights and transistor turns on (or off depending on wiring) — design for active HIGH to simplify code.

Option B — Isolated rectifier + comparator (if you want precise threshold)
 1. Use transformer -> rectifier -> smoothing -> comparator (LM358) with opto-isolator for final isolation to microcontroller.

Proteus Schematic step-by-step (quick guide):
 1. Place Arduino UNO (from Proteus library) on sheet.
 2. Place 4N35 (or PC817) optocoupler. Place a diode bridge & resistor chain from the AC source to opto LED if simulating AC.
 3. Connect opto transistor side: collector -> 5V through 10k, emitter -> GND, collector also -> Arduino D2.
 4. Add status LED at Arduino pin 13 (or onboard LED). Add buzzer to pin 8.
 5. Add Virtual Terminal and connect Arduino TX to the terminal RX to view Serial prints (set 9600 baud).
 6. Power Arduino in Proteus (use DC 5V supply or the UNO part provides power).
 7. Run simulation. Toggle the AC source amplitude or disconnect to simulate line break. Observe LED/buzzer/serial output.

Bill of Materials (BOM) - Simulation:
 - Arduino UNO (or ATmega328P + parts)
 - 4N35 optocoupler (or PC817)
 - Resistors: 10k (pull-up), series resistor for opto LED (value depends on line voltage in sim)
 - LED + 330Ω resistor
 - Buzzer (active) or piezo + driver transistor
 - Bridge rectifier (if AC) + smoothing cap (10uF)
 - AC source (SINE) or VDC for the monitored line

Proteus tips:
 - If using Arduino UNO model in Proteus, load the compiled .HEX of the sketch into the UNO properties. Proteus will not directly accept .ino files.
 - To generate HEX: compile the sketch in Arduino IDE and copy the generated .hex from the build folder, then point the Arduino component in Proteus to that HEX file.
 - Virtual Terminal: Place it and connect to the UNO TX pin to see Serial.println outputs.
 - If you don't have an optocoupler model, you can simulate logic by using relays or using a voltage source and voltage divider but keep safety in mind.

Performance tuning:
 - Adjust ABSENT_THRESHOLD_MS in the sketch to tune detection sensitivity (e.g., 1000 ms for faster detection, >5000 ms to avoid false alarms).
 - Add software filtering (sample multiple reads) to avoid false triggers due to noise or AC zero-crossing — e.g., sample 5 times over 100ms and majority-vote.

Advanced additions (optional):
 - SMS or notification via GSM module (simulate SIM900 in Proteus) on confirmed break.
 - Log events to SD card (module available in Proteus library).
 - Use interrupts on pin change for lower-power or faster detection.
 - Add RTC timestamping for event logs.

Files provided:
 - line_break_detector.ino  (Arduino sketch)

How to get the .HEX for Proteus (quick):
 1. Open Arduino IDE, paste the sketch, select correct board (Arduino Uno), and click Sketch -> Export Compiled Binary.
 2. After compilation, click the small message at the bottom or open the sketch folder -> look in the build folder for the .hex file.
 3. In Proteus, double-click UNO, set Program File to the .hex path, run simulation.

If you would like, I can:
 - Provide an ATmega328P C Makefile + avr-gcc compiled .hex (if you want me to attempt to compile here — but I may not have avr-gcc available in this environment).
 - Create a Proteus .DSN file skeleton (text guidance) — however Proteus project files are binary and editing/creating them here is unreliable.