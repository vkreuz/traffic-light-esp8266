-- Traffic Light Configuration
-- Color constants for WS2812 LEDs (RGB values)

local config = {}

-- Device mode: "MASTER" or "SLAVE"
config.MODE = "SLAVE"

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
    MASTER_GREEN = 5000,
    MASTER_CLEAR = 4000,
    SLAVE_GREEN = 5000,
    SLAVE_CLEAR = 4000,
    AMBER = 1800,
    RED_AMBER = 1000,
    SLAVE_TIMEOUT = 10000 -- Slave flashes amber if no command for 10 seconds
}

-- WiFi Configuration
config.WIFI = {
    -- WiFi mode: "MESH" (AP+STA) or "STATION" (connect to existing AP)
    MODE = "MESH",
    SSID = "traffic_light",
    PASSWORD = "",  -- Empty password for open network
    -- Use DHCP or static IP (STATION mode only, set USE_DHCP to true for DHCP)
    USE_DHCP = false,
    -- Static IP configuration
    STATIC_IP = {
        MASTER = "192.168.4.1",
        SLAVE = "192.168.4.2"
    },
    NETMASK = "255.255.255.0",
    GATEWAY = "192.168.4.1", -- Router IP (needed for routing even on local network)
    -- Peer IP (who to send commands to / receive from)
    PEER_IP = {
        MASTER = "192.168.4.2", -- Master sends to slave
        SLAVE = "192.168.4.1"   -- Slave listens from master
    },
    -- UDP port for communication
    PORT = 8888
}

return config
