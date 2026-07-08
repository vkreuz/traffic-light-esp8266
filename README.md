# Traffic Light Controller for NodeMCU

A two-way traffic light system using NodeMCU with WS2812 LEDs and WiFi mesh communication.

## Hardware

- NodeMCU (ESP8266)
- WS2812 LED strip (21 LEDs total)
  - 7 green LEDs
  - 7 amber LEDs
  - 7 red LEDs

## Files

- `config.lua` - Configuration constants (colors, timing, WiFi settings)
- `wifi_module.lua` - WiFi AP+STA setup and UDP communication
- `traffic_light.lua` - Traffic light state machine and LED control
- `init.lua` - Entry point

## Configuration

Edit `config.lua` to set the device mode:

```lua
config.MODE = "MASTER"  -- or "SLAVE"
```

### Master Device
- IP: 192.168.4.1
- Runs simple control loop: GREEN → RED (BOTH_RED) → RED → RED (BOTH_RED) → repeat
- Uses unified transition function for state changes
- Sends RED/GREEN commands to slave after completing transitions
- Master and slave show opposite states during traffic flow

### Slave Device
- IP: 192.168.4.2
- Listens for RED/GREEN commands from master
- Uses same unified transition function as master
- Transitions through AMBER when receiving RED command
- Transitions through RED_AMBER when receiving GREEN command
- Flashes amber if no commands received for 3 seconds (timeout)

## Traffic Light Logic

**Master control loop:**
1. GREEN (5 seconds)
2. RED (2 seconds) - BOTH_RED clearing time
3. RED (5 seconds)
4. RED (2 seconds) - BOTH_RED clearing time
→ Repeat

**Unified transition function (both master and slave):**
- When transitioning to RED: show AMBER (2s) then RED
- When transitioning to GREEN: show RED_AMBER (1s) then GREEN
- Master sends command to slave immediately when starting transition

**Slave behavior:**
- Receives RED/GREEN command from master
- Uses same transition function as master (without sending commands)
- BOTH_RED periods ensure traffic clears the single-lane road

**State table:**
| Master | Slave | Duration |
|--------|-------|----------|
| GREEN  | RED   | 5 sec    |
| RED    | RED   | 2 sec (BOTH_RED) |
| RED    | GREEN | 5 sec    |
| RED    | RED   | 2 sec (BOTH_RED) |

**Transitions (handled by unified function):**
- To RED: AMBER (2s) → RED
- To GREEN: RED_AMBER (1s) → GREEN

## WiFi Network

- SSID: semafor_mesh
- Password: trafficlight123
- Mode: AP+STA (mesh)
- Static IPs configured
- UDP communication on port 8888

## Installation

Upload files to NodeMCU using your preferred tool:
- luatool
- nodemcu-uploader
- ESPlorer

## Usage

1. Set `config.MODE` to "MASTER" on one device and "SLAVE" on the other
2. Upload all files to both devices
3. Power on both devices
4. Master will start the sequence and send commands to slave
5. Slave will follow master's commands with appropriate transitions (AMBER/RED_AMBER)

## Safety Features

- Slave flashes amber if master connection lost (3 second timeout)
- BOTH_RED period (2 seconds) ensures traffic clears the single-lane road before direction change
- Master and slave are never both GREEN at the same time
- AMBER and RED_AMBER transitions provide safe direction changes
