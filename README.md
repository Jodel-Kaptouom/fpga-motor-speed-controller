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

| Modul | Datei | Beschreibung |
|---|---|---|
| PWM-Generator | `rtl/pwm_generator.vhd` | Erzeugt ein 20-kHz-PWM-Signal mit variablem Tastverhältnis (0–100 %) bei 50-MHz-Takt |
| PI-Regler | `rtl/pi_controller.vhd` | Digitaler PI-Regler im geschlossenen Regelkreis |
| Top Level | `rtl/top_level.vhd` | Integration beider Module (in Arbeit) |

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

Die Grenzfälle duty_cycle = 0 und duty_cycle = 100 werden explizit behandelt, um ein konstantes Signal ohne Einzel-Takt-Glitch zu garantieren.

### Simulationsergebnisse PWM-Generator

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
| `OUT_MAX` | 100 | Obere Ausgangsgrenze (Anti-Windup) |
| `OUT_MIN` | 0 | Untere Ausgangsgrenze (Anti-Windup) |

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

Der Regler berechnet pro Taktzyklus (wenn `enable = '1'`) :

```
Fehler(k)    = Sollwert(k) − Istwert(k)
Integral(k)  = Integral(k−1) + Fehler(k)
Ausgang(k)   = KP × Fehler(k) + KI × Integral(k)
```

Der Ausgang wird auf `[OUT_MIN, OUT_MAX]` begrenzt (Sättigung). Alle Berechnungen erfolgen mit VHDL-Variablen, um Pipeline-Verzögerungen durch Signal-Latenz zu vermeiden. Der Reset ist asynchron und setzt Integral und Ausgang sofort auf 0.

### Simulationsergebnisse PI-Regler

| Fall | Beschreibung | Erwartetes Verhalten | Ergebnis |
|---|---|---|---|
| 1 | Konvergenz: measured 50→68, setpoint=70 | output steigt auf OUT_MAX (Integral lädt) | ✅ |
| 2 | Überschwingen: measured=80, 85 | output bleibt bei OUT_MAX=100 | ✅ |
| 3 | Störung nach unten: measured=55 | output bleibt gesättigt (Integral noch geladen) | ✅ |
| 4 | Negative Fehler: setpoint=30, measured=80 | output fällt auf OUT_MIN=0 | ✅ |
| 5 | enable=0 | output eingefroren, keine Akkumulation | ✅ |
| 6 | Reset während Betrieb | output sofort auf 0 | ✅ |

**GTKWave-Signalverlauf, Konvergenz und Sättigung (300 µs → 1 ms):**

![PI-Simulation](doc/pi_simulation.png)

---

## Simulation ausführen

### Voraussetzungen
- [GHDL 6.0.0](https://github.com/ghdl/ghdl/releases) (mcode, Windows/Linux)
- [GTKWave 3.3.127](https://sourceforge.net/projects/gtkwave/)

### PWM-Generator

```bash
ghdl -a rtl/pwm_generator.vhd
ghdl -a sim/tb_pwm_generator.vhd
ghdl -e tb_pwm_generator
ghdl -r tb_pwm_generator --vcd=sim/pwm_waves.vcd --stop-time=1ms
gtkwave sim/pwm_waves.vcd
```

### PI-Regler

```bash
ghdl -a rtl/pi_controller.vhd
ghdl -a sim/tb_pi_controller.vhd
ghdl -e tb_pi_controller
ghdl -r tb_pi_controller --vcd=sim/pi_waves.vcd --stop-time=3ms
gtkwave sim/pi_waves.vcd
```

---

## Projektstruktur

```
fpga-motor-speed-controller/
├── rtl/
│   ├── pwm_generator.vhd       ✅ validiert
│   ├── pi_controller.vhd       ✅ validiert
│   └── top_level.vhd           🔧 in Arbeit
├── sim/
│   ├── tb_pwm_generator.vhd    ✅ validiert
│   ├── tb_pi_controller.vhd    ✅ validiert
│   └── tb_top_level.vhd        🔧 in Arbeit
├── doc/
│   ├── architecture.svg
│   ├── pwm_simulation.png
│   └── pi_simulation.png
└── README.md
```

---

## Hintergrund und Motivation

Dieses Projekt wurde als persönliches Übungsprojekt entwickelt, um VHDL-Entwurf im Kontext der Leistungselektronik zu vertiefen, insbesondere die Erzeugung hochfrequenter PWM-Signale und die digitale Drehzahlregelung, die das Herzstück moderner industrieller Frequenzumrichter bilden (SD4x-Architektur).

Es ergänzt eine praktische FPGA-Entwicklungserfahrung auf dem Cyclone V (Quartus Prime, Avalon-MM-Bus, Riviera-PRO), die im Rahmen einer Werkstudententätigkeit bei Kappa Optronics erworben wurde.

---

## Autor

**Baurel Kaptouom**
M.Eng. Elektrotechnik und Informationstechnik, HAWK Göttingen
[github.com/Jodel-Kaptouom](https://github.com/Jodel-Kaptouom)