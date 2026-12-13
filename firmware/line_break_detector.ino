/*
  Line Break Detector (Arduino sketch)
  - Input pin reads presence of AC line via isolation (optocoupler or rectifier + voltage divider)
  - If line is present, LED_ON. If line is absent for more than threshold, alarm.
  Hardware expectation (Proteus simulation):
   - Optocoupler output -> Arduino digital pin 2 (active HIGH when line present)
   - Status LED -> pin 13
   - Buzzer -> pin 8 (active HIGH)
*/
const int LINE_PIN = 2;      // digital input from optocoupler/isolator
const int LED_PIN = 13;      // status LED
const int BUZZER_PIN = 8;    // alarm buzzer

const unsigned long ABSENT_THRESHOLD_MS = 3000; // time to confirm break (3s)
unsigned long lastSeenMillis = 0;
bool linePresent = false;

void setup() {
  pinMode(LINE_PIN, INPUT); // expect HIGH when AC present (through optocoupler)
  pinMode(LED_PIN, OUTPUT);
  pinMode(BUZZER_PIN, OUTPUT);
  digitalWrite(LED_PIN, LOW);
  digitalWrite(BUZZER_PIN, LOW);
  Serial.begin(9600);
  Serial.println("Line Break Detector started");
  lastSeenMillis = millis();
}

void loop() {
  int val = digitalRead(LINE_PIN);
  unsigned long now = millis();
  if (val == HIGH) {
    // line present
    lastSeenMillis = now;
    if (!linePresent) {
      linePresent = true;
      Serial.println("Line present");
    }
    digitalWrite(LED_PIN, HIGH);
    digitalWrite(BUZZER_PIN, LOW);
  } else {
    // line not detected right now - check threshold
    if (now - lastSeenMillis >= ABSENT_THRESHOLD_MS) {
      // confirmed break
      if (linePresent) {
        linePresent = false;
        Serial.println("Line BROKEN (confirmed)");
      }
      digitalWrite(LED_PIN, LOW);
      // alarm pattern
      tone(BUZZER_PIN, 1000);
      delay(200);
      noTone(BUZZER_PIN);
      delay(200);
    } else {
      // waiting for confirmation
      digitalWrite(LED_PIN, HIGH); // keep LED on until confirmed absent
      digitalWrite(BUZZER_PIN, LOW);
    }
  }
  delay(100); // small debounce / poll interval
}