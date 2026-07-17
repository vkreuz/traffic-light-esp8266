-- WiFi Module for Master/Slave Communication
local config = require("config")

local wifi_module = {}

local udp_socket = nil
local last_command_time = 0
local command_callback = nil

-- Initialize WiFi in MESH or STATION mode
function wifi_module.init()
    print("Initializing WiFi in " .. config.WIFI.MODE .. " mode...")

    -- Initialize last command time
    last_command_time = tmr.time()

    if config.WIFI.MODE == "MESH" then
        -- Configure WiFi as AP+STA (mesh network)
        wifi.setmode(wifi.STATIONAP)

        -- Configure AP
        if config.WIFI.PASSWORD == "" then
            -- Open network
            wifi.ap.config({
                ssid = config.WIFI.SSID,
                auth = wifi.OPEN
            })
        else
            -- Secured network
            wifi.ap.config({
                ssid = config.WIFI.SSID,
                pwd = config.WIFI.PASSWORD,
                auth = wifi.WPA_PSK
            })
        end

        -- Configure static IP based on mode
        local static_ip = config.MODE == "MASTER" and config.WIFI.STATIC_IP.MASTER or config.WIFI.STATIC_IP.SLAVE
        wifi.sta.setip({
            ip = static_ip,
            netmask = config.WIFI.NETMASK,
            gateway = config.WIFI.GATEWAY
        })

        -- Connect to AP (mesh network)
        if config.WIFI.PASSWORD == "" then
            -- Open network
            wifi.sta.config({
                ssid = config.WIFI.SSID,
                auto = true
            })
        else
            -- Secured network
            wifi.sta.config({
                ssid = config.WIFI.SSID,
                pwd = config.WIFI.PASSWORD,
                auto = true
            })
        end
    else
        -- Configure WiFi as Station only (connect to existing AP)
        wifi.setmode(wifi.STATION)

        -- Configure static IP if not using DHCP
        if not config.WIFI.USE_DHCP then
            local static_ip = config.MODE == "MASTER" and config.WIFI.STATIC_IP.MASTER or config.WIFI.STATIC_IP.SLAVE
            wifi.sta.setip({
                ip = static_ip,
                netmask = config.WIFI.NETMASK,
                gateway = config.WIFI.GATEWAY
            })
        end

        -- Connect to AP
        wifi.sta.config({
            ssid = config.WIFI.SSID,
            pwd = config.WIFI.PASSWORD,
            auto = true
        })
    end

    -- Wait for connection
    local connection_timer = tmr:create()
    connection_timer:alarm(1000, tmr.ALARM_AUTO, function()
        if wifi.sta.getip() then
            print("WiFi connected. IP: " .. wifi.sta.getip())
            connection_timer:stop()
            connection_timer = nil
            -- Wait a bit for routing to stabilize
            tmr.create():alarm(2000, tmr.ALARM_SINGLE, function()
                wifi_module.setup_udp()
            end)
        else
            print("Connecting to WiFi...")
        end
    end)
end

-- Setup UDP socket for communication
function wifi_module.setup_udp()
    print("Setting up UDP socket...")

    if config.MODE == "SLAVE" then
        -- Slave listens for commands using net.UDP
        udp_socket = net.createUDPSocket()
        udp_socket:listen(config.WIFI.PORT)
        udp_socket:on("receive", function(s, data, port, ip)
            print("Received command from " .. ip .. ":" .. port .. " - " .. data)
            last_command_time = tmr.time()
            if command_callback then
                command_callback(data)
            end
        end)
        print("Slave listening on port " .. config.WIFI.PORT)
    else
        -- Master creates UDP socket for sending (reuse for all commands)
        udp_socket = net.createUDPSocket()
        print("Master ready to send commands to " .. config.WIFI.PEER_IP.MASTER)
    end
end

-- Send command to peer (master only)
function wifi_module.send_command(command)
    if config.MODE ~= "MASTER" then
        print("Only master can send commands")
        return false
    end

    -- Reuse existing UDP socket
    if udp_socket then
        local success, err = pcall(function()
            udp_socket:send(config.WIFI.PORT, config.WIFI.PEER_IP.MASTER, command)
        end)
        if success then
            print("Sent command: " .. command)
            return true
        else
            print("Failed to send command: " .. tostring(err))
            return false
        end
    else
        print("UDP socket not initialized")
        return false
    end
end

-- Check for slave timeout (no commands from master)
function wifi_module.check_slave_timeout()
    if config.MODE ~= "SLAVE" then
        return false
    end
    
    local current_time = tmr.time()
    -- Handle timer overflow (tmr.time() wraps every ~71 minutes)
    if current_time < last_command_time then
        last_command_time = current_time
        return false
    end
    
    local time_since_last = (current_time - last_command_time) * 1000 -- convert to ms
    return time_since_last > config.TIMING.SLAVE_TIMEOUT
end

-- Register callback for received commands (slave only)
function wifi_module.on_command(callback)
    command_callback = callback
end

-- Get current mode
function wifi_module.get_mode()
    return config.MODE
end

return wifi_module
