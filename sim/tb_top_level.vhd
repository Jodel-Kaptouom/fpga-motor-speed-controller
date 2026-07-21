library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_top_level is
end entity tb_top_level;

architecture sim of tb_top_level is
    component top_level is 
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
    end component;

    signal clk         : std_logic := '0';
    signal rst         : std_logic := '1';
    signal enable      : std_logic := '0';
    signal setpoint    : integer range 0 to 100 := 0;
    signal duty_cycle  : integer range 0 to 100 := 0;
    signal measured    : integer range 0 to 100 := 0;
    signal pwm_out     : std_logic;
begin 
    UUT : top_level 
        generic map (
            CLK_FREQ => 50_000_000,
            PWM_FREQ => 20_000,
            KP => 1,
            KI => 0
        )
        port map (
            clk => clk,
            rst => rst,
            enable => enable,
            setpoint => setpoint,
            duty_cycle => duty_cycle,
            measured => measured,
            pwm_out => pwm_out
        );

    clk_process : process
    begin
        clk <= '0';
        wait for 10 ns;
        clk <= '1';
        wait for 10 ns;
    end process;
    stim_process : process
    begin
        rst <= '1';
        wait for 100 ns;
        rst <= '0';
        wait for 100 ns;
        enable <= '1';
        -- Rampe douce pour éviter une saturation immédiate du PI.
        setpoint <= 20;
        measured <= 0;
        wait for 500 us;
        setpoint <= 40;
        measured <= 15;
        wait for 500 us;
        setpoint <= 60;
        measured <= 35;
        wait for 500 us;
        setpoint <= 80;
        measured <= 55;
        wait for 500 us;
        measured <= 70;  -- erreur faible positive
        wait for 500 us;
        measured <= 80;  -- erreur nulle
        wait for 500 us;
        measured <= 90;  -- dépassement, correction à la baisse
        wait for 500 us;
        wait;
    end process;
end architecture sim;