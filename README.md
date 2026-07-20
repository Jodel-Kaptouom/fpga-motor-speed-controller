# FPGA Motor Speed Controller

A digital motor speed controller implemented in VHDL, targeting Intel Cyclone V FPGAs.  
Simulated using Questa-Intel FPGA Starter Edition (Quartus Prime Lite 23.1.1).

This project demonstrates FPGA-based drive control concepts relevant to industrial  
frequency converter architectures (e.g. SD4x-style platforms as used in high-speed  
motor drive applications).

---

## Architecture

```
         duty_cycle (0–100%)
               │
               ▼
┌──────────────────────────┐        ┌──────────────────────────┐
│      pi_controller       │──────▶│      pwm_generator       │──▶ pwm_out
│  (digital speed control) │        │  (PWM signal generator)  │
└──────────────────────────┘        └──────────────────────────┘
         ▲
    speed_error
  (setpoint − feedback)
```

The top-level module connects a digital PI controller to a PWM generator.  
The PI controller computes the duty cycle from the speed error (setpoint − feedback).  
The PWM generator converts that duty cycle into a pulse-width modulated output signal  
suitable for driving a motor inverter stage.

---

## Modules

| File | Description | Status |
|---|---|---|
| `rtl/pwm_generator.vhd` | Parametric PWM generator (frequency + duty cycle) | ✅ Done |
| `rtl/pi_controller.vhd` | Fixed-point digital PI speed controller | 🔄 In progress |
| `rtl/top_level.vhd` | Top-level integration of PI + PWM | ⏳ Planned |
| `sim/tb_pwm_generator.vhd` | Testbench for PWM generator | ⏳ Planned |
| `sim/tb_pi_controller.vhd` | Testbench for PI controller | ⏳ Planned |
| `sim/tb_top_level.vhd` | Full system testbench | ⏳ Planned |

---

## PWM Generator — `rtl/pwm_generator.vhd`

Generates a PWM signal at a configurable frequency and duty cycle.

### Parameters

| Generic | Default | Description |
|---|---|---|
| `CLK_FREQ` | 50 000 000 | System clock frequency in Hz |
| `PWM_FREQ` | 20 000 | PWM output frequency in Hz |

### Timing example (default values)

```
CLK_FREQ = 50 MHz  →  clock period = 20 ns
PWM_FREQ = 20 kHz  →  PWM period   = 50 µs = 2500 clock cycles

duty_cycle = 75%   →  HIGH for 1875 cycles (37.5 µs)
                       LOW  for  625 cycles (12.5 µs)
```

### Ports

| Port | Direction | Type | Description |
|---|---|---|---|
| `clk` | in | std_logic | System clock |
| `rst` | in | std_logic | Asynchronous active-high reset |
| `duty_cycle` | in | integer 0–100 | Duty cycle in percent |
| `pwm_out` | out | std_logic | PWM output signal |

---

## Development Environment

| Tool | Version |
|---|---|
| Intel Quartus Prime Lite | 23.1.1 |
| Questa-Intel FPGA Starter Edition | 23.1.1 |
| Target device family | Intel Cyclone V |

No physical FPGA board is required — all validation is performed through HDL simulation.

---

## Author

Jodel Baurel Kaptouom Fotso  
M.Eng. Elektrotechnik und Informationstechnik — HAWK Göttingen  
[github.com/Jodel-Kaptouom](https://github.com/Jodel-Kaptouom)
