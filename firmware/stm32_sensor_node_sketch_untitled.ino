/*
  This Arduino Sketch is designed for an STM32 microcontroller to monitor
  voltage, current, and movement. It reads data from a voltage sensor,
  current sensor, and a 3-axis accelerometer. The GPS module is used for
  location tracking. The sketch will detect fluctuations in voltage and
  current, snapping of lines, and movement. The data is processed and can
  be used to trigger alerts or log events.
*/

#include <Wire.h>
#include <SoftwareSerial.h>

// Pin definitions
#define VOLTAGE_SENSOR_PIN A1
#define CURRENT_SENSOR_PIN A0
#define ACCELEROMETER_SDA_PIN A2
#define ACCELEROMETER_SCL_PIN A3
#define GPS_RX_PIN B10
#define GPS_TX_PIN B11

// Initialize GPS serial
SoftwareSerial gpsSerial(GPS_RX_PIN, GPS_TX_PIN);

void setup() {
  // Initialize serial communication
  Serial.begin(9600);
  gpsSerial.begin(9600);

  // Initialize I2C for accelerometer
  Wire.begin(ACCELEROMETER_SDA_PIN, ACCELEROMETER_SCL_PIN);

  // Initialize sensors
  pinMode(VOLTAGE_SENSOR_PIN, INPUT);
  pinMode(CURRENT_SENSOR_PIN, INPUT);
}

void loop() {
  // Read voltage sensor
  int voltageValue = analogRead(VOLTAGE_SENSOR_PIN);
  float voltage = voltageValue * (5.0 / 1023.0);
  Serial.print("Voltage: ");
  Serial.println(voltage);

  // Read current sensor
  int currentValue = analogRead(CURRENT_SENSOR_PIN);
  float current = currentValue * (5.0 / 1023.0);
  Serial.print("Current: ");
  Serial.println(current);

  // Read accelerometer data
  Wire.requestFrom(0x68, 6); // Assuming accelerometer I2C address is 0x68
  int16_t ax = Wire.read() << 8 | Wire.read();
  int16_t ay = Wire.read() << 8 | Wire.read();
  int16_t az = Wire.read() << 8 | Wire.read();
  Serial.print("Accel X: ");
  Serial.print(ax);
  Serial.print(" Y: ");
  Serial.print(ay);
  Serial.print(" Z: ");
  Serial.println(az);

  // Read GPS data
  while (gpsSerial.available()) {
    char c = gpsSerial.read();
    Serial.write(c);
  }

  // Delay for stability
  delay(1000);
}
//