library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;
entity pi_controller is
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
end entity pi_controller;
architecture rtl of pi_controller is
    -- signal error       : integer range -100 to 100 := 0;
    -- signal integral    : integer range -100 to 100 := 0;
    -- signal proportional: integer range -100 to 100 := 0;
    -- signal control     : integer range -100 to 100 := 0;

-- begin 
--     process (clk, rst)
--         begin
--             if rst = '1' then
--                 integral <= 0;
--                 output <= 0;
--             elsif rising_edge(clk) then
--                 if enable = '1' then
--                     error <= setpoint - measured;
--                     integral <= integral + error;
--                     proportional <= KP * error;
--                     control <= proportional + KI * integral;
--                     if control > OUT_MAX then 
--                         output <= OUT_MAX;
--                     elsif control < OUT_MIN then 
--                         output <= OUT_MIN;
--                     else 
--                         output <= control;
--                     end if; 
--                 end if;
--             end if;
--     end process;
-- end architecture rtl;
begin
    process (clk, rst)
        variable v_error    : integer;
        variable v_integral : integer;
        variable v_control  : integer;
    begin
        if rst = '1' then
            v_integral := 0;
            output <= 0;
        elsif rising_edge(clk) then
            if enable = '1' then
                v_error    := setpoint - measured;
                v_integral := v_integral + v_error;
                v_control  := KP * v_error + KI * v_integral;

                if v_control > OUT_MAX then
                    output <= OUT_MAX;
                elsif v_control < OUT_MIN then
                    output <= OUT_MIN;
                else
                    output <= v_control;
                end if;
            end if;
        end if;
    end process;
end architecture rtl;