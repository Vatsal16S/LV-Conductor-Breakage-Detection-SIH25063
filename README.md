# LV Overhead Conductor Breakage Detection (SIH25063)

**Smart India Hackathon 2025 — Problem Statement ID: SIH25063**  
**Problem Statement Title:** Fault Detection in LV Conduction Line  
**Theme:** Disaster Management | **Category:** Hardware  
**Team:** Comms2 (Team ID: 250201) | **Faculty Mentor:** Dr. Vibha Patel

---

## Repository Structure

- **`docs/`** — Pitch decks (`LV.pdf`, `LV finalized.pdf`), system architecture & research documents (`System Architecture.docx`, `lv research 11.docx`, `sih research lv.docx`), literature background (`lv_distribution_network_background.html`), block diagram PDF, and component/MCU selection sheets (`Book1.xlsx`, `mcopt.xlsx`, `Component-Function-ExampleModel-Reference.csv`).
- **`firmware/`** — Arduino line-break detection sketch (`line_break_detector.ino`), Proteus simulation guide (`Proteus_instructions.md`), and early STM32 sensor-node Arduino sketch (`stm32_sensor_node_sketch_untitled.ino`, originally `untitled.m`).
- **`simulations/matlab/`** — MATLAB scripts (`sih.m`, `untitled3.m`–`untitled7.m`, `untitled11.m`, `untitled2333.m`), Simulink model (`untitled1222.slx`), workspace data (`untitled.mat`), and generated sensor plots (`plots/sensor_plot_01.png`–`04.png`).
- **`simulations/antenna_dipole/`** — Sub-GHz (600–900 MHz) half-wave dipole antenna MATLAB design script (`untitleders.m`) and outputs (`dipole_outputs/`).
- **`diagrams_and_circuits/`** — System block diagrams (`.png`, `.svg`, `.jpg`) and Cirkit Designer STM32 Blue Pill sensor-node hardware schematics (`circuit_image.png`, `circuit_image (1).png`, `stm32-blue-pill.jpg`).
