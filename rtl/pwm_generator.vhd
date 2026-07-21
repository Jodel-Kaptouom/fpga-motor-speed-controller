library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity pwm_generator is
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
end entity pwm_generator;

architecture rtl of pwm_generator is
    constant COUNTER_MAX : integer := CLK_FREQ / PWM_FREQ - 1;
    signal counter : integer range 0 to COUNTER_MAX := 0;
begin

    process(clk, rst)
    begin
        if rst = '1' then
            counter <= 0;
            pwm_out <= '0';
        elsif rising_edge(clk) then
            if counter < COUNTER_MAX then
                counter <= counter + 1;
            else
                counter <= 0;
            end if;
         
            if duty_cycle = 100 then
                pwm_out <= '1';
            elsif duty_cycle = 0 then
                pwm_out <= '0';
            elsif counter < (duty_cycle * COUNTER_MAX) / 100 then
                pwm_out <= '1';
            else
                pwm_out <= '0';
            end if;
        end if;
    end process;
end architecture rtl;