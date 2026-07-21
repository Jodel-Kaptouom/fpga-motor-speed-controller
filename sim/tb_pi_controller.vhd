library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity tb_pi_controller is
end entity tb_pi_controller;

architecture sim of tb_pi_controller is 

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
    signal clk        : std_logic := '0';
    signal rst        : std_logic := '0';
    signal output    : integer range 0 to 100 := 0;

    signal enable     : std_logic := '0';
    signal setpoint   : integer range 0 to 100 := 0;
    signal measured   : integer range 0 to 100 := 0;

begin 
    
    uut : pi_controller 
        generic map (
            KP => 10,
            KI => 1,
            OUT_MAX => 100,
            OUT_MIN => 0
        )
        port map (
            clk => clk,
            rst => rst,
            enable => enable,
            setpoint => setpoint,
            measured => measured,
            output => output
        );
    clk_process : process
    begin
        clk <= '0';
        wait for 10 ns;
        clk <= '1';
        wait for 10 ns;
    end process;
    pi_process : process
    begin
        -- Reset initial
        rst <= '1';
        wait for 100 us;
        rst <= '0';
        wait for 100 us;

        -- Activation du régulateur
        enable <= '1';
        setpoint <= 70;
        wait for 100 us;

        -- Convergence progressive vers le setpoint
        measured <= 50;
        wait for 100 us;
        measured <= 60;
        wait for 100 us;
        measured <= 65;
        wait for 100 us;
        measured <= 68;
        wait for 100 us;

        -- Dépassement → saturation haute (OUT_MAX)
        measured <= 80;
        wait for 200 us;
        measured <= 85;
        wait for 200 us;

        -- Perturbation vers le bas
        measured <= 55;
        wait for 200 us;

        -- Saturation basse (OUT_MIN) : erreur fortement négative
        setpoint <= 30;
        measured <= 80;
        wait for 200 us;

        -- Gel du régulateur (enable = '0')
        enable <= '0';
        measured <= 40;
        wait for 200 us;
        enable <= '1';
        wait for 200 us;

        -- Reset en cours de fonctionnement
        rst <= '1';
        wait for 100 ns;
        rst <= '0';
        setpoint <= 70;
        measured <= 50;
        wait for 300 us;

        wait;
    end process;
end architecture sim;