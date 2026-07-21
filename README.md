# fpga-motor-speed-controller

FPGA-basierter digitaler Motordrehzahlregler in VHDL, ausgelegt für die Intel-Cyclone-V-Architektur. Das Projekt zeigt einen PWM-Generator und einen digitalen PI-Drehzahlregler in einer geschlossenen Regelkreisarchitektur, direkt inspiriert vom SD4x-Plattformansatz moderner industrieller Frequenzumrichter.

Reines Simulationsprojekt (keine physische Hardware erforderlich). Entwickelt mit GHDL 6.0.0 und GTKWave 3.3.127.

---

## Architektur

```
Sollwert ──► [Σ] ──► [ PI-Regler ] ──► [ PWM-Generator ] ──► Motor
              ▲                                                   │
              └──────────────── Drehzahlrückführung (Tachometer) ┘
                                (im FPGA : Cyclone V)
```

| Modul | Datei | Status | Beschreibung |
|---|---|---|---|
| PWM-Generator | `rtl/pwm_generator.vhd` | ✅ validiert | Erzeugt ein 20-kHz-PWM-Signal mit variablem Tastverhältnis (0–100 %) bei 50-MHz-Takt |
| PI-Regler | `rtl/pi_controller.vhd` | ✅ validiert | Digitaler PI-Regler im geschlossenen Regelkreis |
| Top Level | `rtl/top_level.vhd` | ✅ validiert | Integration beider Module, vollständiger Regelkreis |

---

## PWM-Generator

### Generics

| Generic | Standardwert | Beschreibung |
|---|---|---|
| `CLK_FREQ` | 50 000 000 | Taktfrequenz in Hz |
| `PWM_FREQ` | 20 000 | PWM-Frequenz in Hz |

### Schnittstelle

```vhdl
entity pwm_generator is
    generic (
        CLK_FREQ   : integer := 50_000_000;
        PWM_FREQ   : integer := 20_000
    );
    port (
        clk        : in  std_logic;
        rst        : in  std_logic;
        duty_cycle : in  integer range 0 to 100;
        pwm_out    : out std_logic
    );
end entity pwm_generator;
```

### Funktionsprinzip

Der 50-MHz-Takt wird so geteilt, dass eine PWM-Periode 2 500 Taktzyklen umfasst (= 50 µs bei 20 kHz). Ein zyklischer Zähler vergleicht seinen Wert mit dem aus `duty_cycle` berechneten Schwellenwert:

```
COUNTER_MAX = CLK_FREQ / PWM_FREQ - 1 = 2499
Schwellenwert = (duty_cycle × COUNTER_MAX) / 100
pwm_out = '1'  wenn Zähler < Schwellenwert
pwm_out = '0'  sonst
```

Die Grenzfälle duty_cycle = 0 und duty_cycle = 100 werden explizit behandelt.

### Simulationsergebnisse

| Fall | duty_cycle | Erwartetes Verhalten | Ergebnis |
|---|---|---|---|
| 1 | 0 % | pwm_out dauerhaft '0' | ✅ |
| 2 | 50 % | gleiche '1'/'0'-Impulse | ✅ |
| 3 | 75 % | '1' während 75 % der Periode | ✅ |
| 4 | 100 % | pwm_out dauerhaft '1' | ✅ |

**GTKWave-Signalverlauf, Tastverhältnis 50 %, 75 %, 100 % (300 µs → 700 µs):**

![PWM-Simulation](doc/pwm_simulation.png)

---

## PI-Regler

### Generics

| Generic | Standardwert | Beschreibung |
|---|---|---|
| `KP` | 10 | Proportionalverstärkung |
| `KI` | 1 | Integralverstärkung |
| `OUT_MAX` | 100 | Obere Ausgangsgrenze (Sättigung) |
| `OUT_MIN` | 0 | Untere Ausgangsgrenze (Sättigung) |

### Schnittstelle

```vhdl
entity pi_controller is
    generic (
        KP      : integer := 10;
        KI      : integer := 1;
        OUT_MAX : integer := 100;
        OUT_MIN : integer := 0
    );
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        enable   : in  std_logic;
        setpoint : in  integer range 0 to 100;
        measured : in  integer range 0 to 100;
        output   : out integer range 0 to 100
    );
end entity pi_controller;
```

### Funktionsprinzip

Der Regler berechnet pro Taktzyklus (wenn `enable = '1'`):

```
Fehler(k)   = Sollwert(k) − Istwert(k)
Integral(k) = Integral(k−1) + Fehler(k)
Ausgang(k)  = KP × Fehler(k) + KI × Integral(k)
```

Der Ausgang wird auf `[OUT_MIN, OUT_MAX]` begrenzt. Alle Berechnungen erfolgen mit VHDL-Variablen, um Pipeline-Verzögerungen zu vermeiden. Reset ist asynchron.

### Simulationsergebnisse

| Fall | Beschreibung | Ergebnis |
|---|---|---|
| 1 | Konvergenz: measured 50→68, setpoint=70 | ✅ output steigt auf OUT_MAX |
| 2 | Überschwingen: measured=80, 85 | ✅ output bleibt bei 100 (gesättigt) |
| 3 | Störung nach unten: measured=55 | ✅ output bleibt gesättigt |
| 4 | Negative Fehler: setpoint=30, measured=80 | ✅ output fällt auf OUT_MIN=0 |
| 5 | enable=0 | ✅ output eingefroren |
| 6 | Reset während Betrieb | ✅ output sofort auf 0 |

**GTKWave-Signalverlauf, Konvergenz und Sättigung (300 µs → 1 ms):**

![PI-Simulation](doc/pi_simulation.png)

---

## Top Level, Geschlossener Regelkreis

### Schnittstelle

```vhdl
entity top_level is
    generic (
        CLK_FREQ : integer := 50_000_000;
        PWM_FREQ : integer := 20_000;
        KP       : integer := 10;
        KI       : integer := 1
    );
    port (
        clk      : in  std_logic;
        rst      : in  std_logic;
        enable   : in  std_logic;
        setpoint : in  integer range 0 to 100;
        measured : in  integer range 0 to 100;
        pwm_out  : out std_logic
    );
end entity top_level;
```

### Funktionsprinzip

Das Top-Level-Modul verbindet PI-Regler und PWM-Generator in Kaskade. Der interne `duty_cycle`-Bus überträgt den Reglerausgang direkt an den PWM-Eingang:

```
setpoint ──► PI-Regler ──► duty_cycle ──► PWM-Generator ──► pwm_out
measured ──►                                    ▲
                                           (50 MHz Takt)
```

### Simulationsergebnisse

Simulation mit KP=1, KI=0 (reiner P-Regler) für klare Sichtbarkeit der PWM-Variation:

| Schritt | setpoint | measured | duty_cycle | Verhalten |
|---|---|---|---|---|
| 1 | 20 | 0 | 20 | PWM bei 20 % |
| 2 | 40 | 15 | 25 | PWM steigt |
| 3 | 60 | 35 | 25 | PWM stabil |
| 4 | 80 | 55 | 25 | PWM stabil |
| 5 | 80 | 70 | 10 | PWM sinkt |
| 6 | 80 | 80 | 0 | Fehler = 0 → PWM aus |
| 7 | 80 | 90 | 0 | Überschwingen → OUT_MIN |

**GTKWave-Signalverlauf, vollständiger Regelkreis (500 µs → 2,5 ms):**

![Top-Level-Simulation](doc/top_simulation.png)

---

## Simulation ausführen

### Voraussetzungen
- [GHDL 6.0.0](https://github.com/ghdl/ghdl/releases) (mcode, Windows/Linux)
- [GTKWave 3.3.127](https://sourceforge.net/projects/gtkwave/)

### Alle Module kompilieren

```bash
ghdl -a rtl/pwm_generator.vhd
ghdl -a rtl/pi_controller.vhd
ghdl -a rtl/top_level.vhd
```

### PWM-Generator simulieren

```bash
ghdl -a sim/tb_pwm_generator.vhd
ghdl -e tb_pwm_generator
ghdl -r tb_pwm_generator --vcd=sim/pwm_waves.vcd --stop-time=1ms
gtkwave sim/pwm_waves.vcd
```

### PI-Regler simulieren

```bash
ghdl -a sim/tb_pi_controller.vhd
ghdl -e tb_pi_controller
ghdl -r tb_pi_controller --vcd=sim/pi_waves.vcd --stop-time=3ms
gtkwave sim/pi_waves.vcd
```

### Top Level simulieren

```bash
ghdl -a sim/tb_top_level.vhd
ghdl -e tb_top_level
ghdl -r tb_top_level --vcd=sim/top_waves.vcd --stop-time=4ms
gtkwave sim/top_waves.vcd
```

---

## Projektstruktur

```
fpga-motor-speed-controller/
├── rtl/
│   ├── pwm_generator.vhd       ✅ validiert
│   ├── pi_controller.vhd       ✅ validiert
│   └── top_level.vhd           ✅ validiert
├── sim/
│   ├── tb_pwm_generator.vhd    ✅ validiert
│   ├── tb_pi_controller.vhd    ✅ validiert
│   └── tb_top_level.vhd        ✅ validiert
├── doc/
│   ├── architecture.svg
│   ├── pwm_simulation.png
│   ├── pi_simulation.png
│   └── top_simulation.png
└── README.md
```

---

## Hintergrund und Motivation

Dieses Projekt wurde als persönliches Übungsprojekt entwickelt, um VHDL-Entwurf im Kontext der Leistungselektronik zu vertiefen, insbesondere die Erzeugung hochfrequenter PWM-Signale und die digitale Drehzahlregelung, die das Herzstück moderner industrieller Frequenzumrichter bilden (SD4x-Architektur).

Es ergänzt eine praktische FPGA-Entwicklungserfahrung auf dem Cyclone V (Quartus Prime, Avalon-MM-Bus, Riviera-PRO), die im Rahmen einer Werkstudententätigkeit bei Kappa Optronics erworben wurde.

---

## Autor

** Baurel Kaptouom**
M.Eng. Elektrotechnik und Informationstechnik, HAWK Göttingen
[github.com/Jodel-Kaptouom](https://github.com/Jodel-Kaptouom)