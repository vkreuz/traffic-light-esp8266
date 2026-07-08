-- Traffic Light Configuration
-- Color constants for WS2812 LEDs (RGB values)

local config = {}

-- Device mode: "MASTER" or "SLAVE"
config.MODE = "MASTER"

-- LED configuration
config.LEDS_PER_COLOR = 7
config.TOTAL_LEDS = 21  -- 3 colors * 7 LEDs each

-- LED positions
config.GREEN_START = 0
config.AMBER_START = 7
config.RED_START = 14

-- Color definitions (RGB values 0-255)
config.COLORS = {
    OFF = {0, 0, 0},
    GREEN = {0, 96, 0},
    AMBER = {128, 35, 0},
    RED = {128, 0, 0}
}

-- Timing constants (in milliseconds)
config.TIMING = {
    GREEN = 5000,      -- 5 seconds
    AMBER = 2000,     -- 2 seconds
    RED = 5000,       -- 5 seconds
    RED_AMBER = 1000, -- 1 second
    BOTH_RED = 2000,  -- 2 seconds (both directions red - clearing time)
    SLAVE_TIMEOUT = 4000 -- Slave flashes amber if no command for 4 seconds
}

-- WiFi Configuration (AP+STA mode for mesh)
config.WIFI = {
    SSID = "semafor_mesh",
    PASSWORD = "",  -- Empty password for open network
    -- Static IP configuration
    STATIC_IP = {
        MASTER = "192.168.4.1",
        SLAVE = "192.168.4.2"
    },
    NETMASK = "255.255.255.0",
    GATEWAY = "192.168.4.1",
    -- Peer IP (who to send commands to / receive from)
    PEER_IP = {
        MASTER = "192.168.4.2", -- Master sends to slave
        SLAVE = "192.168.4.1"   -- Slave listens from master
    },
    -- UDP port for communication
    PORT = 8888
}

return config
