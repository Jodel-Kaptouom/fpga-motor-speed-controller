library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity top_level is 
    generic (
        CLK_FREQ : integer := 50_000_000;  -- 50 MHz
        PWM_FREQ : integer := 20_000;     -- 20 kHz
        KP       : integer := 1;
        KI       : integer := 0
    );
    port(
        clk         : in  std_logic;
        rst         : in  std_logic;
        enable      : in  std_logic;
        duty_cycle  : inout integer range 0 to 100;
        setpoint    : in  integer range 0 to 100;
        measured    : in  integer range 0 to 100;
        pwm_out     : out std_logic
    );
    end entity top_level;

architecture rtl of top_level is 
    component pi_controller is 
        generic (
            KP          : integer := 10;
            KI          : integer := 1;
            OUT_MAX     : integer := 100;
            OUT_MIN     : integer := 0
        );
        port (
            clk         : in  std_logic;
            rst         : in  std_logic;
            enable      : in  std_logic;
            setpoint    : in  integer range 0 to 100;
            measured    : in  integer range 0 to 100;
            output      : out integer range 0 to 100
        );
    end component;
    component pwm_generator is
        generic (
            CLK_FREQ    : integer := 50_000_000;  -- 50 MHz
            PWM_FREQ    : integer := 20_000     -- 20 kHz
        );
        port (
            clk         : in  std_logic;
            rst         : in  std_logic;
            duty_cycle  : in  integer range 0 to 100;  -- en %
            pwm_out     : out std_logic
        );
    end component;
    --  signal duty_cycle : integer range 0 to 100 := 0; 
    begin 
        U_PI : pi_controller 
            generic map (
                KP => KP,
                KI => KI,
                OUT_MAX => 100,
                OUT_MIN => 0
            )
            port map (
                clk => clk,
                rst => rst,
                setpoint => setpoint,
                measured => measured,
                output => duty_cycle,
                enable => enable
            );
        U_PWM : pwm_generator
            generic map (
                CLK_FREQ => CLK_FREQ,
                PWM_FREQ => PWM_FREQ
            )
            port map (
                clk => clk,
                rst => rst,
                duty_cycle => duty_cycle,
                pwm_out => pwm_out
            );
end architecture rtl;