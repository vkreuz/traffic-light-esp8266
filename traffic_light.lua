-- Traffic Light Controller Module
local config = require("config")
local wifi_module = require("wifi_module")

local traffic_light = {}

-- Current state
local current_state = "GREEN"
local timer = nil
local flash_timer = nil
local is_flashing = false

-- Master control loop states (simple RED/GREEN with BOTH_RED)
local master_control_loop = {
    {state = "GREEN", duration = config.TIMING.GREEN},
    {state = "RED", duration = config.TIMING.BOTH_RED},   -- BOTH_RED clearing
    {state = "RED", duration = config.TIMING.RED},
    {state = "RED", duration = config.TIMING.BOTH_RED}    -- BOTH_RED clearing
}
local control_index = 1

-- Convert RGB table to string for WS2812
local function rgb_to_string(r, g, b)
    return string.char(g, r, b)
end

-- Set LEDs for a specific color range
local function set_color_range(start_led, num_leds, color)
    local color_rgb = config.COLORS[color]
    local led_string = ""
    
    for i = 1, num_leds do
        led_string = led_string .. rgb_to_string(color_rgb[1], color_rgb[2], color_rgb[3])
    end
    
    return led_string
end

-- Set all LEDs to off
local function all_off()
    local off_string = ""
    for i = 1, config.TOTAL_LEDS do
        off_string = off_string .. rgb_to_string(0, 0, 0)
    end
    ws2812.write(off_string)
end

-- Display the current state
local function display_state(state_name)
    local led_string = ""
    
    if state_name == "RED_AMBER" then
        -- Multiple colors
        led_string = led_string .. set_color_range(config.GREEN_START, config.LEDS_PER_COLOR, "OFF")
        led_string = led_string .. set_color_range(config.AMBER_START, config.LEDS_PER_COLOR, "AMBER")
        led_string = led_string .. set_color_range(config.RED_START, config.LEDS_PER_COLOR, "RED")
    else
        -- Single color state (GREEN, AMBER, or RED)
        led_string = led_string .. set_color_range(config.GREEN_START, config.LEDS_PER_COLOR, state_name == "GREEN" and "GREEN" or "OFF")
        led_string = led_string .. set_color_range(config.AMBER_START, config.LEDS_PER_COLOR, state_name == "AMBER" and "AMBER" or "OFF")
        led_string = led_string .. set_color_range(config.RED_START, config.LEDS_PER_COLOR, state_name == "RED" and "RED" or "OFF")
    end
    
    ws2812.write(led_string)
    print("Traffic Light: " .. state_name)
end

-- Unified transition function (used by both master and slave)
-- target_state: "RED" or "GREEN"
-- is_local: true if called locally (master), false if from network (slave)
local function transition_to_state(target_state, is_local)
    -- Stop any existing timer
    if timer then
        timer:stop()
        timer = nil
    end
    
    -- If this is master, send command to slave immediately when starting transition
    if is_local and wifi_module.get_mode() == "MASTER" then
        wifi_module.send_command(target_state)
    end
    
    -- Determine transition based on target state
    if target_state == "RED" then
        -- Transition to RED through AMBER
        current_state = "AMBER"
        display_state(current_state)
        
        -- After AMBER duration, go to RED
        timer = tmr:create()
        timer:alarm(config.TIMING.AMBER, tmr.ALARM_SINGLE, function()
            current_state = "RED"
            display_state(current_state)
            timer = nil
        end)
    elseif target_state == "GREEN" then
        -- Transition to GREEN through RED_AMBER
        current_state = "RED_AMBER"
        display_state(current_state)
        
        -- After RED_AMBER duration, go to GREEN
        timer = tmr:create()
        timer:alarm(config.TIMING.RED_AMBER, tmr.ALARM_SINGLE, function()
            current_state = "GREEN"
            display_state(current_state)
            timer = nil
        end)
    end
end

-- Master control loop - advances to next control state
local function next_control_state()
    control_index = control_index + 1
    if control_index > #master_control_loop then
        control_index = 1
    end
    
    local control = master_control_loop[control_index]
    
    -- Only transition if target state actually changes
    local prev_control = master_control_loop[control_index - 1] or master_control_loop[#master_control_loop]
    if control.state ~= prev_control.state then
        -- State changed - transition and send command
        transition_to_state(control.state, true)
    else
        -- State same - just set the state directly without transition
        current_state = control.state
        display_state(current_state)
    end
    
    -- Schedule next control state
    local control_timer = tmr:create()
    control_timer:alarm(control.duration, tmr.ALARM_SINGLE, next_control_state)
end

-- Stop the traffic light
function traffic_light.stop()
    if timer then
        timer:stop()
        timer = nil
    end
    if flash_timer then
        flash_timer:stop()
        flash_timer = nil
    end
    is_flashing = false
    all_off()
    print("Traffic Light stopped")
end

-- Flash amber LED (for slave timeout)
local function flash_amber()
    is_flashing = not is_flashing
    local led_string = ""
    
    -- Green off
    led_string = led_string .. set_color_range(config.GREEN_START, config.LEDS_PER_COLOR, "OFF")
    -- Amber flashing
    led_string = led_string .. set_color_range(config.AMBER_START, config.LEDS_PER_COLOR, is_flashing and "AMBER" or "OFF")
    -- Red off
    led_string = led_string .. set_color_range(config.RED_START, config.LEDS_PER_COLOR, "OFF")
    
    ws2812.write(led_string)
end

-- Start flashing amber (slave timeout)
local function start_flashing()
    if flash_timer then
        flash_timer:stop()
    end
    is_flashing = false
    flash_timer = tmr:create()
    flash_timer:alarm(500, tmr.ALARM_AUTO, flash_amber)
    print("Slave timeout - flashing amber")
end

-- Stop flashing amber
local function stop_flashing()
    if flash_timer then
        flash_timer:stop()
        flash_timer = nil
    end
    is_flashing = false
end

-- Handle received command (slave)
local function handle_command(command)
    stop_flashing()
    
    -- Parse command: "RED" or "GREEN"
    local target_state = command:match("^(RED|GREEN)$")
    if target_state then
        print("Received command: " .. target_state)
        -- Use unified transition function (is_local = false for slave)
        transition_to_state(target_state, false)
    end
end

-- Check slave timeout (slave only)
local function check_slave_timeout()
    if wifi_module.get_mode() == "SLAVE" then
        if wifi_module.check_slave_timeout() and not flash_timer then
            start_flashing()
        end
    end
end

-- Initialize the traffic light
function traffic_light.init()
    -- Initialize WiFi
    wifi_module.init()
    
    -- Initialize WS2812
    ws2812.init()
    
    -- Set up command callback for slave
    if wifi_module.get_mode() == "SLAVE" then
        wifi_module.on_command(handle_command)
        -- Slave starts with RED (opposite of master's GREEN)
        current_state = "RED"
        display_state(current_state)
        
        -- Slave: check for timeout periodically
        local timeout_timer = tmr:create()
        timeout_timer:alarm(1000, tmr.ALARM_AUTO, check_slave_timeout)
    else
        -- Master starts control loop with GREEN
        control_index = 1
        local control = master_control_loop[control_index]
        transition_to_state(control.state, true)
        
        -- Start master control loop
        local control_timer = tmr:create()
        control_timer:alarm(control.duration, tmr.ALARM_SINGLE, next_control_state)
    end
    
    print("Traffic Light initialized as " .. wifi_module.get_mode())
end

return traffic_light
