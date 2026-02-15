-------------------------------------------------------------------------------
-- VGA_Square Component - Butterfly Escape Game
-- FIXED VERSION: Complete oval path with 32 points and proper chain movement
-------------------------------------------------------------------------------
library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.STD_LOGIC_UNSIGNED.ALL;
use IEEE.NUMERIC_STD.ALL;

entity VGA_Square is
    PORT (
        CLK_50MHz : IN STD_LOGIC;
        RESET     : IN STD_LOGIC;
        ColorOut  : OUT STD_LOGIC_VECTOR(11 DOWNTO 0);
        ScanlineX : IN STD_LOGIC_VECTOR(10 DOWNTO 0);
        ScanlineY : IN STD_LOGIC_VECTOR(10 DOWNTO 0);
        key  : IN STD_LOGIC_VECTOR(3 DOWNTO 0);
        HEX0 : OUT STD_LOGIC_VECTOR(6 DOWNTO 0);
        HEX1 : OUT STD_LOGIC_VECTOR(6 DOWNTO 0);
        HEX2 : OUT STD_LOGIC_VECTOR(6 DOWNTO 0);
        HEX3 : OUT STD_LOGIC_VECTOR(6 DOWNTO 0);
        HEX4 : OUT STD_LOGIC_VECTOR(6 DOWNTO 0);
        HEX5 : OUT STD_LOGIC_VECTOR(6 DOWNTO 0);
        LEDR : OUT STD_LOGIC_VECTOR(9 DOWNTO 0)
    );
end VGA_Square;

architecture Behavioral of VGA_Square is

    -- 7-segment decoder
    function convSEG (N : std_logic_vector(3 downto 0)) return std_logic_vector is
        variable ans : std_logic_vector(6 downto 0);
    begin
        case N is
            when "0000" => ans := "1000000";  when "0001" => ans := "1111001";
            when "0010" => ans := "0100100";  when "0011" => ans := "0110000";
            when "0100" => ans := "0011001";  when "0101" => ans := "0010010";
            when "0110" => ans := "0000010";  when "0111" => ans := "1111000";
            when "1000" => ans := "0000000";  when "1001" => ans := "0010000";
            when "1010" => ans := "0001000";  when "1011" => ans := "0000011";
            when "1100" => ans := "1000110";  when "1101" => ans := "0100001";
            when "1110" => ans := "0000110";  when "1111" => ans := "0001110";
            when others => ans := "1111111";
        end case;
        return ans;
    end function convSEG;

    -------------------------------------------------------------------------
    -- GAME CONSTANTS
    -------------------------------------------------------------------------
    constant BALL_SIZE : integer := 10;
    constant MAX_BALLS : integer := 32;
    constant PATH_POINTS : integer := 32;  -- Back to 32 points
    
    constant SHOOTER_X : integer := 320;
    constant SHOOTER_Y : integer := 450;
    
    constant CENTER_X : integer := 320;
    constant CENTER_Y : integer := 240;
    constant RADIUS_X : integer := 190;
    constant RADIUS_Y : integer := 110;
    
    -- Colors (RGB 4-4-4)
    constant COLOR_RED    : std_logic_vector(11 downto 0) := "111100000000";
    constant COLOR_GREEN  : std_logic_vector(11 downto 0) := "000011110000";
    constant COLOR_BLUE   : std_logic_vector(11 downto 0) := "000000001111";
    constant COLOR_YELLOW : std_logic_vector(11 downto 0) := "111111110000";
    constant COLOR_WHITE  : std_logic_vector(11 downto 0) := "111111111111";
    constant COLOR_BG     : std_logic_vector(11 downto 0) := "001000100011";
    constant COLOR_PATH   : std_logic_vector(11 downto 0) := "010101010101";
    
    -------------------------------------------------------------------------
    -- PRECOMPUTED TABLES (ROM) - 32 POINT COMPLETE OVAL
    -------------------------------------------------------------------------
    type trig_table_32 is array (0 to 31) of integer range -256 to 256;
    type trig_table_64 is array (0 to 63) of integer range -256 to 256;
    
    -- Precomputed sine wave for 32 points (complete circle)
    constant sin_table_32 : trig_table_32 := (
        0, 50, 98, 142, 181, 212, 236, 251,
        256, 251, 236, 212, 181, 142, 98, 50,
        0, -50, -98, -142, -181, -212, -236, -251,
        -256, -251, -236, -212, -181, -142, -98, -50
    );
    
    -- 64-point sine table for velocity/aiming
    constant sin_table_64 : trig_table_64 := (
        0, 25, 50, 74, 98, 120, 142, 162,
        181, 197, 212, 225, 236, 245, 251, 255,
        256, 255, 251, 245, 236, 225, 212, 197,
        181, 162, 142, 120, 98, 74, 50, 25,
        0, -25, -50, -74, -98, -120, -142, -162,
        -181, -197, -212, -225, -236, -245, -251, -255,
        -256, -255, -251, -245, -236, -225, -212, -197,
        -181, -162, -142, -120, -98, -74, -50, -25
    );
    
    function get_cos_32(idx : integer) return integer is
        variable cos_idx : integer;
    begin
        -- Cosine is sine shifted by 90 degrees (8 positions for 32-point table)
        cos_idx := (idx + 8) mod PATH_POINTS;
        if cos_idx >= 0 and cos_idx < PATH_POINTS then
            return sin_table_32(cos_idx);
        else
            return 0;
        end if;
    end function;
    
    function get_cos_64(idx : integer) return integer is
        variable cos_idx : integer;
    begin
        -- Cosine is sine shifted by 90 degrees (16 positions for 64-point table)
        cos_idx := (idx + 16) mod 64;
        if cos_idx >= 0 and cos_idx < 64 then
            return sin_table_64(cos_idx);
        else
            return 0;
        end if;
    end function;
    
    -- Path coordinates - 32 POINT COMPLETE OVAL
    type path_array is array (0 to PATH_POINTS-1) of integer range 0 to 639;
    type path_array_y is array (0 to PATH_POINTS-1) of integer range 0 to 479;
    
    function init_path_x return path_array is
        variable result : path_array;
        variable temp : integer;
    begin
        for i in 0 to PATH_POINTS-1 loop
            temp := (RADIUS_X * get_cos_32(i)) / 256;
            result(i) := CENTER_X + temp;
            -- Clamp to screen bounds
            if result(i) < 0 then
                result(i) := 0;
            elsif result(i) > 639 then
                result(i) := 639;
            end if;
        end loop;
        return result;
    end function;
    
    function init_path_y return path_array_y is
        variable result : path_array_y;
        variable temp : integer;
    begin
        for i in 0 to PATH_POINTS-1 loop
            temp := (RADIUS_Y * sin_table_32(i)) / 256;
            result(i) := CENTER_Y + temp;
            -- Clamp to screen bounds
            if result(i) < 0 then
                result(i) := 0;
            elsif result(i) > 479 then
                result(i) := 479;
            end if;
        end loop;
        return result;
    end function;
    
    constant path_x : path_array := init_path_x;
    constant path_y : path_array_y := init_path_y;
    
    -- Velocity and aim tables (using 64-point table for angles for finer control)
    type velocity_table is array (0 to 63) of integer range -20 to 20;
    
    function init_vel_x return velocity_table is
        variable result : velocity_table;
    begin
        for i in 0 to 63 loop
            result(i) := (get_cos_64(i) * 5) / 256;
        end loop;
        return result;
    end function;
    
    function init_vel_y return velocity_table is
        variable result : velocity_table;
    begin
        for i in 0 to 63 loop
            result(i) := -(sin_table_64(i) * 5) / 256;
        end loop;
        return result;
    end function;
    
    constant velocity_x_table : velocity_table := init_vel_x;
    constant velocity_y_table : velocity_table := init_vel_y;
    
    type aim_table is array (0 to 63) of integer range 0 to 639;
    type aim_table_y is array (0 to 63) of integer range 0 to 510;
    
    function init_aim_x return aim_table is
        variable result : aim_table;
    begin
        for i in 0 to 63 loop
            result(i) := SHOOTER_X + (get_cos_64(i) * 40) / 256;
        end loop;
        return result;
    end function;
    
    function init_aim_y return aim_table_y is
        variable result : aim_table_y;
        variable temp : integer;
    begin
        for i in 0 to 63 loop
            temp := SHOOTER_Y - (sin_table_64(i) * 40) / 256;
            if temp < 0 then
                result(i) := 0;
            elsif temp > 510 then
                result(i) := 510;
            else
                result(i) := temp;
            end if;
        end loop;
        return result;
    end function;
    
    constant aim_x_table : aim_table := init_aim_x;
    constant aim_y_table : aim_table_y := init_aim_y;
    
    -------------------------------------------------------------------------
    -- GAME STATE
    -------------------------------------------------------------------------
    type game_state_type is (INIT, PLAYING, WIN, LOSE);
    signal game_state : game_state_type := INIT;
    
    -- Ball chain storage
    type ball_color_array is array (0 to MAX_BALLS-1) of std_logic_vector(1 downto 0);
    signal ball_chain : ball_color_array;
    signal chain_length : integer range 0 to MAX_BALLS := 0;
    signal chain_position : integer range 0 to PATH_POINTS-1 := 0;
    
    -- Shooter state
    signal shoot_angle : integer range 0 to 63 := 16;
    signal shooter_ball_color : std_logic_vector(1 downto 0) := "00";
    signal shooter_ball_x : integer range -100 to 740 := SHOOTER_X;
    signal shooter_ball_y : integer range -100 to 580 := SHOOTER_Y;
    signal shooter_active : std_logic := '0';
    signal shooter_dx : integer range -20 to 20 := 0;
    signal shooter_dy : integer range -20 to 20 := 0;
    
    signal balls_destroyed : integer range 0 to 255 := 0;
    signal game_clock : integer range 0 to 50000000 := 0;
    signal spawn_clock : integer range 0 to 100000000 := 0;
    signal move_clock : integer range 0 to 200000000 := 0;
    
    signal pseudo_rand : std_logic_vector(31 downto 0) := (0 => '1', others => '0');
    
    signal key_prev : std_logic_vector(3 downto 0) := "1111";
    signal key_pressed : std_logic_vector(3 downto 0) := "0000";
    
    -------------------------------------------------------------------------
    -- OPTIMIZED RENDERING FUNCTIONS
    -------------------------------------------------------------------------
    
    function get_color(idx : std_logic_vector(1 downto 0)) return std_logic_vector is
    begin
        case idx is
            when "00" => return COLOR_RED;
            when "01" => return COLOR_GREEN;
            when "10" => return COLOR_BLUE;
            when "11" => return COLOR_YELLOW;
            when others => return COLOR_WHITE;
        end case;
    end function;
    
    -- Fast distance check using bounding box
    function in_ball_range(px, py, bx, by, size : integer) return boolean is
        variable dx, dy : integer;
    begin
        dx := px - bx;
        dy := py - by;
        -- Check bounding box first (faster)
        if (dx >= -size) and (dx <= size) and (dy >= -size) and (dy <= size) then
            -- Then check circle (more accurate)
            return (dx*dx + dy*dy) <= (size*size);
        end if;
        return false;
    end function;

begin

    -------------------------------------------------------------------------
    -- LFSR
    -------------------------------------------------------------------------
    process(CLK_50MHz)
        function lfsr32(x : std_logic_vector(31 downto 0)) return std_logic_vector is
        begin
            return x(30 downto 0) & (x(0) xnor x(1) xnor x(21) xnor x(31));
        end function;
    begin
        if rising_edge(CLK_50MHz) then
            if RESET = '0' then
                pseudo_rand <= (0 => '1', others => '0');
            else
                pseudo_rand <= lfsr32(pseudo_rand);
            end if;
        end if;
    end process;

    -------------------------------------------------------------------------
    -- BUTTON DEBOUNCING
    -------------------------------------------------------------------------
    process(CLK_50MHz)
    begin
        if rising_edge(CLK_50MHz) then
            if RESET = '0' then
                key_prev <= "1111";
                key_pressed <= "0000";
            else
                key_prev <= key;
                for i in 0 to 3 loop
                    if key_prev(i) = '1' and key(i) = '0' then
                        key_pressed(i) <= '1';
                    else
                        key_pressed(i) <= '0';
                    end if;
                end loop;
            end if;
        end if;
    end process;

    -------------------------------------------------------------------------
    -- GAME LOGIC - FIXED CHAIN MOVEMENT
    -------------------------------------------------------------------------
    process(CLK_50MHz)
        variable match_len : integer;
        variable match_color : integer;
        variable insert_pos : integer;
        variable dx, dy : integer;
        variable dx_abs, dy_abs : integer;
        variable collision_detected : boolean;
    begin
        if rising_edge(CLK_50MHz) then
            if RESET = '0' then
                game_state <= INIT;
                balls_destroyed <= 0;
                chain_length <= 0;
                chain_position <= 0;
                shooter_active <= '0';
                shoot_angle <= 16;
                game_clock <= 0;
                spawn_clock <= 0;
                move_clock <= 0;
                
                for i in 0 to MAX_BALLS-1 loop
                    ball_chain(i) <= "00";
                end loop;
                
                shooter_ball_color <= pseudo_rand(1 downto 0);
                
            else
                game_clock <= game_clock + 1;
                move_clock <= move_clock + 1;
                
                case game_state is
                    when INIT =>
                        game_state <= PLAYING;
                        chain_length <= 3;
                        chain_position <= 0;
                        ball_chain(0) <= "00";
                        ball_chain(1) <= "01";
                        ball_chain(2) <= "10";
                        
                    when PLAYING =>
                        -- Handle shooter angle adjustment
                        if key_pressed(0) = '1' then
                            if shoot_angle > 4 then
                                shoot_angle <= shoot_angle - 1;
                            end if;
                        elsif key_pressed(1) = '1' then
                            if shoot_angle < 28 then
                                shoot_angle <= shoot_angle + 1;
                            end if;
                        end if;
                        
                        -- Fire projectile
                        if key_pressed(2) = '1' and shooter_active = '0' then
                            shooter_active <= '1';
                            shooter_ball_x <= SHOOTER_X;
                            shooter_ball_y <= SHOOTER_Y;
                            shooter_dx <= velocity_x_table(shoot_angle);
                            shooter_dy <= velocity_y_table(shoot_angle);
                        end if;
                        
                        -- Move projectile and check collisions
                        if shooter_active = '1' and game_clock mod 100000 = 0 then
                            shooter_ball_x <= shooter_ball_x + shooter_dx;
                            shooter_ball_y <= shooter_ball_y + shooter_dy;
                            
                            collision_detected := false;
                            for i in 0 to MAX_BALLS-1 loop
                                if i < chain_length and not collision_detected then
                                    dx := shooter_ball_x - path_x((chain_position + i) mod PATH_POINTS);
                                    dy := shooter_ball_y - path_y((chain_position + i) mod PATH_POINTS);
                                    
                                    if dx < 0 then dx_abs := -dx; else dx_abs := dx; end if;
                                    if dy < 0 then dy_abs := -dy; else dy_abs := dy; end if;
                                    
                                    if (dx_abs + dy_abs) < 20 then
                                        collision_detected := true;
                                        
                                        if chain_length < MAX_BALLS then
                                            -- Insert new ball into chain
                                            for j in MAX_BALLS-1 downto i+1 loop
                                                if j > 0 then
                                                    ball_chain(j) <= ball_chain(j-1);
                                                end if;
                                            end loop;
                                            
                                            ball_chain(i) <= shooter_ball_color;
                                            chain_length <= chain_length + 1;
                                            
                                            -- Check for matches of 3 or more
                                            match_len := 1;
                                            match_color := to_integer(unsigned(shooter_ball_color));
                                            
                                            -- Check backwards
                                            if i > 0 then
                                                for j in 1 to i loop
                                                    if ball_chain(i-j) = shooter_ball_color then
                                                        match_len := match_len + 1;
                                                    else
                                                        exit;
                                                    end if;
                                                end loop;
                                            end if;
                                            
                                            -- Check forwards
                                            for j in i+1 to MAX_BALLS-1 loop
                                                if j < chain_length and ball_chain(j) = shooter_ball_color then
                                                    match_len := match_len + 1;
                                                else
                                                    exit;
                                                end if;
                                            end loop;
                                            
                                            -- Remove matches if 3 or more
                                            if match_len >= 3 then
                                                insert_pos := i;
                                                while insert_pos > 0 and ball_chain(insert_pos-1) = shooter_ball_color loop
                                                    insert_pos := insert_pos - 1;
                                                end loop;
                                                
                                                -- Shift chain to remove matched balls
                                                for j in 0 to MAX_BALLS-1 loop
                                                    if j >= insert_pos and (j + match_len) < MAX_BALLS then
                                                        ball_chain(j) <= ball_chain(j + match_len);
                                                    end if;
                                                end loop;
                                                
                                                chain_length <= chain_length - match_len;
                                                balls_destroyed <= balls_destroyed + match_len;
                                            end if;
                                        end if;
                                        
                                        shooter_active <= '0';
                                        shooter_ball_color <= pseudo_rand(1 downto 0);
                                    end if;
                                end if;
                            end loop;
                            
                            -- Remove projectile if out of bounds
                            if shooter_ball_x < 0 or shooter_ball_x > 640 or shooter_ball_y < 0 then
                                shooter_active <= '0';
                                shooter_ball_color <= pseudo_rand(1 downto 0);
                            end if;
                        end if;
                        
                        -- SPAWN NEW BALLS AT START OF CHAIN
                        spawn_clock <= spawn_clock + 1;
                        if spawn_clock > 80000000 and chain_length < MAX_BALLS - 1 then
                            spawn_clock <= 0;
                            
                            -- Only spawn if we have room
                            if chain_length < MAX_BALLS then
                                -- Shift chain to make room at position 0
                                for i in MAX_BALLS-1 downto 1 loop
                                    ball_chain(i) <= ball_chain(i-1);
                                end loop;
                                
                                -- Add new ball at position 0
                                ball_chain(0) <= pseudo_rand(1 downto 0);
                                chain_length <= chain_length + 1;
                            end if;
                        end if;
                        
                        -- SEPARATE CHAIN MOVEMENT - MOVES INDEPENDENTLY OF SPAWNING
--                        if move_clock > 100000000 then  -- Move every 2 seconds (at 50MHz)
--                            move_clock <= 0;
--                            
--                            if chain_length > 0 then
--                                if chain_position < PATH_POINTS - 1 then
--                                    chain_position <= chain_position + 1;
--                                else
--                                    chain_position <= 0;
--                                end if;
--                                
--                                -- Check for lose condition
--                                if chain_position >= 25 then  -- Adjusted lose position for 32 points
--                                    game_state <= LOSE;
--                                end if;
--                            end if;
--                        end if;
                        
                        -- Win condition
                        if balls_destroyed >= 15 then
                            game_state <= WIN;
                        end if;
                        if chain_position >= 31 then
                            game_state <= LOSE;
                        end if;
                        
                    when WIN | LOSE =>
                        null;
                end case;
            end if;
        end if;
    end process;

    -------------------------------------------------------------------------
    -- OPTIMIZED RENDERING ENGINE
    -------------------------------------------------------------------------
    process(ScanlineX, ScanlineY, 
            ball_chain, chain_length, chain_position,
            shooter_active, shooter_ball_x, shooter_ball_y, shooter_ball_color,
            shoot_angle, game_state)
        variable px, py : integer;
        variable bx, by : integer;
        variable path_idx : integer;
        variable color_out : std_logic_vector(11 downto 0);
        variable rendered : boolean;
    begin
        -- Convert scanline coordinates
        if ScanlineX'length > 0 and ScanlineY'length > 0 then
            px := to_integer(unsigned(ScanlineX));
            py := to_integer(unsigned(ScanlineY));
        else
            px := 0;
            py := 0;
        end if;
        
        -- Default background color
        color_out := COLOR_BG;
        rendered := false;
        
        -- Only render in playing state
        if game_state = PLAYING then
            
            -- 1. Render path points (small dots along the path)
            for i in 0 to PATH_POINTS-1 loop
                if not rendered then
                    bx := path_x(i);
                    by := path_y(i);
                    if in_ball_range(px, py, bx, by, 2) then
                        color_out := COLOR_PATH;
                        rendered := true;
                    end if;
                end if;
            end loop;
            
            -- 2. Render ball chain
            for i in 0 to MAX_BALLS-1 loop
                if i < chain_length and not rendered then
                    -- Calculate path index for this ball
                    path_idx := (chain_position + i) mod PATH_POINTS;
                    bx := path_x(path_idx);
                    by := path_y(path_idx);
                    
                    if in_ball_range(px, py, bx, by, BALL_SIZE) then
                        color_out := get_color(ball_chain(i));
                        rendered := true;
                    end if;
                end if;
            end loop;
            
            -- 3. Render shooter ball in flight
            if shooter_active = '1' and not rendered then
                if in_ball_range(px, py, shooter_ball_x, shooter_ball_y, BALL_SIZE) then
                    color_out := get_color(shooter_ball_color);
                    rendered := true;
                end if;
            end if;
            
            -- 4. Render shooter at base
            if not rendered and in_ball_range(px, py, SHOOTER_X, SHOOTER_Y, BALL_SIZE + 5) then
                color_out := get_color(shooter_ball_color);
                rendered := true;
            end if;
            
            -- 5. Render aim line indicator
            if not rendered then
                bx := aim_x_table(shoot_angle);
                by := aim_y_table(shoot_angle);
                if in_ball_range(px, py, bx, by, 3) then
                    color_out := COLOR_WHITE;
                    rendered := true;
                end if;
            end if;
            
            -- 6. Render platform/base
            if not rendered then
                if py > SHOOTER_Y + 10 and py < SHOOTER_Y + 15 and
                   px > SHOOTER_X - 25 and px < SHOOTER_X + 25 then
                    color_out := COLOR_WHITE;
                    rendered := true;
                end if;
            end if;
            
        elsif game_state = WIN then
            -- WIN screen: Yellow background
            color_out := COLOR_YELLOW;
        elsif game_state = LOSE then
            -- LOSE screen: Red background
            color_out := COLOR_RED;
        end if;
        
        ColorOut <= color_out;
    end process;

    -------------------------------------------------------------------------
    -- 7-SEGMENT DISPLAY
    -------------------------------------------------------------------------
    process(game_state, balls_destroyed)
    begin
        case game_state is
            when INIT | PLAYING =>
                HEX0 <= convSEG("0001");
                HEX1 <= convSEG("0100");
                HEX2 <= convSEG(std_logic_vector(to_unsigned(balls_destroyed mod 16, 4)));
                HEX3 <= convSEG(std_logic_vector(to_unsigned(balls_destroyed / 16, 4)));
                HEX4 <= "1111111";
                HEX5 <= "1111111";
            when WIN =>
                HEX0 <= "0100001"; HEX1 <= "1000000";
                HEX2 <= "0001110"; HEX3 <= "0000011";
                HEX4 <= "1111111"; HEX5 <= "1111111";
            when LOSE =>
                HEX0 <= "0000110"; HEX1 <= "0010010";
                HEX2 <= "1000000"; HEX3 <= "1000111";
                HEX4 <= "1111111"; HEX5 <= "1111111";
        end case;
    end process;

    -------------------------------------------------------------------------
    -- LED OUTPUT
    -------------------------------------------------------------------------
    process(game_state, chain_length)
    begin
        case game_state is
            when INIT => LEDR <= "0000000001";
            when PLAYING => LEDR <= std_logic_vector(to_unsigned(chain_length, 10));
            when WIN => LEDR <= "1111111111";
            when LOSE => LEDR <= "1010101010";
        end case;
    end process;

end Behavioral;