-- 1. LES BIBLIOTHEQUES
library ieee;
use ieee.std_logic_1164.all;

-- 2. L'ENTITE DU TESTBENCH (toujours vide)
entity tb_pwm_generator is
end entity tb_pwm_generator;

-- 3. L'ARCHITECTURE
architecture sim of tb_pwm_generator is

    -- 3a. Déclaration du composant à tester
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

    -- 3b. Signaux internes qui imitent les fils de connexion
    signal clk        : std_logic := '0';
    signal rst        : std_logic := '0';
    signal duty_cycle : integer range 0 to 100 := 0;
    signal pwm_out    : std_logic;

begin

    -- 4. INSTANCIATION du composant
    UUT : pwm_generator        -- UUT = Unit Under Test
        generic map (
            CLK_FREQ => 50_000_000,
            PWM_FREQ => 20_000
        )
        port map (
            clk => clk,
            rst => rst,
            duty_cycle => duty_cycle,
            pwm_out => pwm_out
        );

    -- 5. GENERATION DE L'HORLOGE
    clk <= not clk after 10 ns;  -- période 20 ns = 50 MHz

    -- 6. STIMULI
    process
    begin
        -- séquence de test
        rst <= '1';
        wait for 100 us;
        rst <= '0';
         -- Cas 1 : duty 0%
        duty_cycle <= 0;
        wait for 200 us;
        -- Cas 2 : duty 50%
        duty_cycle <= 50;
        wait for 200 us;
        -- Cas 3 : duty 75%
        duty_cycle <= 75;
        wait for 200 us;
        -- Cas 4 : duty 100%
        duty_cycle <= 100;
        wait for 200 us;
        -- Fin de la simulation
        wait;
    end process;

end architecture sim;