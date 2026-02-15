# 🦋 Butterfly Escape - FPGA Game

A simplified implementation of the Butterfly Escape game on FPGA using VHDL, designed for the **Altera DE0-CV Cyclone V** board (or Xilinx Spartan6 board).

![License](https://img.shields.io/badge/license-Academic-blue)
![FPGA](https://img.shields.io/badge/FPGA-Altera%20Cyclone%20V-red)
![Language](https://img.shields.io/badge/language-VHDL-orange)

## 📋 Table of Contents

- [Overview](#overview)
- [Features](#features)
- [Hardware Requirements](#hardware-requirements)
- [Game Mechanics](#game-mechanics)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Controls](#controls)
- [Implementation Details](#implementation-details)
- [Bonus Features](#bonus-features)
- [Development Team](#development-team)
- [License](#license)

## 🎮 Overview

Butterfly Escape is a puzzle game where colored balls move along a closed path, and the player must shoot balls to create matching color combinations of three or more to prevent the chain from reaching the end.

This project implements the game logic using VHDL for FPGA boards with VGA output, providing a complete hardware-based gaming experience.

## ✨ Features

### Core Features
- **VGA Display Output** (640x480 @ 60Hz)
- **Closed Path System** - Balls move along a predefined oval path
- **Color Matching Mechanic** - Match 3+ balls of the same color to destroy them
- **Ball Chain System** - Continuous ball spawning and movement
- **Shooter Control** - Adjustable aim angle with button controls
- **Score Tracking** - Real-time display on 7-segment displays
- **Win/Lose Conditions**
  - **Win**: Destroy 15+ balls
  - **Lose**: Ball chain reaches the end of the path

### Visual Elements
- 4 Ball colors (Red, Green, Blue, Yellow)
- Smooth VGA rendering at 25MHz pixel clock
- Path visualization with guide dots
- Aim indicator for shooting direction
- Platform/base graphics

### Board Integration
- 7-segment display shows:
  - Student IDs during gameplay
  - Ball destruction count
  - "BOrd" (Win) or "LOSE" messages
- LED indicators for chain length
- Push-button controls for aiming and shooting
- Reset functionality

## 🔧 Hardware Requirements

### Supported Boards

#### Primary Target: Altera DE0-CV (Cyclone V)
- Altera Cyclone V FPGA (5CEBA4F23C7N)
- 6× 7-segment displays
- 4× Push buttons (KEY[3:0])
- 10× LEDs (LEDR[9:0])
- 10× Switches (SW[9:0])
- VGA port (12-bit color: 4R-4G-4B)
- 50MHz clock input

#### Alternative: Xilinx Spartan6
- Compatible with ISE Xilinx toolchain
- Similar I/O requirements

### External Requirements
- VGA monitor (supporting 640×480 @ 60Hz)
- VGA cable
- USB Blaster (for Altera) or JTAG cable (for Xilinx)

## 🎯 Game Mechanics

### Path System
- Closed oval path with 32 predefined points
- Center at (320, 240) with radius X=190, Y=110
- Balls move along path toward the end point

### Ball Chain
- Multiple colored balls spawn at the start point
- Balls move continuously along the path
- Spawn rate: ~1.6 seconds per ball (configurable)
- Maximum 32 balls in chain

### Shooting Mechanic
- Player shoots from fixed position (320, 450)
- Aim angle adjustable with buttons (64 angle positions)
- Ball velocity: 5 pixels per update
- Shot ball inserts into chain at collision point

### Collision & Matching
- When shot ball hits chain, it inserts between existing balls
- If 3+ consecutive balls of same color form: **they are destroyed**
- Chain segments reconnect after destruction
- Score increments for each destroyed ball

### Win/Lose Conditions
- **Win**: Destroy 15 or more balls total
- **Lose**: Ball chain reaches position 31 (near end)

## 📁 Project Structure

```
butterfly-escape-fpga/
├── README.md                   # This file
├── docs/
│   ├── PROJECT_SPECIFICATION.md  # Original project requirements
│   ├── ARCHITECTURE.md          # Technical architecture details
│   └── USER_GUIDE.md            # User manual and controls
├── src/
│   ├── VGA_Square.vhd          # Main game logic
│   └── VGA_controller.vhd      # VGA timing controller
├── quartus/                    # Quartus project files
│   ├── *.qpf                   # Quartus project file
│   ├── *.qsf                   # Pin assignments
│   └── *.sof/.pof              # Programming files
├── constraints/
│   └── DE0-CV_pins.qsf         # Pin constraint file
└── simulation/
    └── testbenches/            # VHDL testbenches
```

## 🚀 Getting Started

### Prerequisites

**For Altera/Intel FPGA:**
1. Intel Quartus Prime (tested with Quartus 18.1+)
2. ModelSim (for simulation)
3. USB Blaster driver installed

**For Xilinx FPGA:**
1. Xilinx ISE Design Suite
2. Impact tool for programming

### Installation & Programming

#### Step 1: Clone the Repository
```bash
git clone https://github.com/yourusername/butterfly-escape-fpga.git
cd butterfly-escape-fpga
```

#### Step 2: Open Project in Quartus
1. Launch Quartus Prime
2. Open project file: `quartus/ButterflyEscape.qpf`
3. Verify files are loaded in Project Navigator

#### Step 3: Compile the Design
1. Click **Processing → Start Compilation** (Ctrl+L)
2. Wait for compilation to complete
3. Check for errors in Messages window

#### Step 4: Program the FPGA

**Using USB Blaster:**
1. Connect DE0-CV board to PC via USB Blaster
2. Power on the board
3. In Quartus: **Tools → Programmer**
4. Click **Hardware Setup** and select USB-Blaster
5. Add `.sof` file from `quartus/output_files/`
6. Check **Program/Configure** box
7. Click **Start**

**Driver Installation (if needed):**
- Follow "QUARTUS II" guide on project Dropbox
- Install Altera USB Blaster driver manually if not detected

#### Step 5: Connect VGA Monitor
1. Connect VGA cable from board to monitor
2. Monitor should auto-detect 640×480 @ 60Hz signal
3. Press **RESET** button to start game

### Quick Start
1. Press **RESET** (KEY[0] or dedicated reset button)
2. Student IDs appear on 7-segment displays
3. Use **KEY[1]** to rotate aim left
4. Use **KEY[2]** to rotate aim right
5. Press **KEY[3]** to shoot ball
6. Match 3+ colors to destroy balls
7. Win by destroying 15 balls!

## 🎮 Controls

### Button Mapping (DE0-CV)

| Button | Function | Notes |
|--------|----------|-------|
| **RESET** | Reset game | Initializes game state |
| **KEY[1]** | Aim Left | Rotates aim counter-clockwise |
| **KEY[2]** | Aim Right | Rotates aim clockwise |
| **KEY[3]** | Shoot | Launches ball at current angle |

> **Note:** Buttons on DE0-CV are **active LOW** (press = '0')

### Display Outputs

#### 7-Segment Displays
- **HEX5-HEX4**: Unused (blank)
- **HEX3-HEX2**: Score (destroyed ball count) / Status messages
- **HEX1-HEX0**: Student IDs / "BOrd" (Win) / "LOSE" (Lose)

#### LEDs
- **LEDR[9:0]**: Current chain length
- All LEDs flash on win
- Alternating pattern on lose

## 🔬 Implementation Details

### Architecture Overview

```
┌─────────────────────────────────────────────────────┐
│                    CLK_50MHz                        │
└──────────────┬──────────────────────────────────────┘
               │
               ├──> [Clock Divider] ──> CLK_25MHz (VGA)
               │
               ├──> [VGA_controller]
               │     ├─> H-Sync, V-Sync
               │     ├─> RGB Outputs (4-4-4)
               │     └─> ScanlineX, ScanlineY
               │
               └──> [VGA_Square - Game Logic]
                     ├─> Game State Machine
                     ├─> Ball Chain Management
                     ├─> Collision Detection
                     ├─> Rendering Engine
                     └─> Score/Display Logic
```

### VGA Controller (VGA_controller.vhd)
- **Clock**: 50MHz → 25MHz pixel clock
- **Resolution**: 640×480 @ 60Hz
- **Color Depth**: 12-bit RGB (4 bits per channel)
- **Timing**: Standard VGA timing (VESA)

Key Parameters:
```vhdl
HDisplayArea: 640 pixels
HLimit:       800 pixels (total)
HSyncWidth:   96 pixels
VDisplayArea: 480 lines
VLimit:       525 lines (total)
VSyncWidth:   2 lines
```

### Game Logic (VGA_Square.vhd)

#### State Machine
```vhdl
type GameState is (INIT, PLAYING, WIN, LOSE);
```

- **INIT**: Reset state, initialize game
- **PLAYING**: Active gameplay
- **WIN**: Player destroyed 15+ balls
- **LOSE**: Chain reached end position

#### Path Generation
- 32-point closed oval path using precomputed sine/cosine tables
- Efficient ROM-based lookup (no real-time trigonometry)

```vhdl
path_x(i) = CENTER_X + (RADIUS_X × cos(i×11.25°))
path_y(i) = CENTER_Y + (RADIUS_Y × sin(i×11.25°))
```

#### Ball Management
- Array of 32 balls with color properties
- Position calculated via modular arithmetic
- Chain advancement independent of spawning

#### Collision Detection
```vhdl
function in_ball_range(px, py, bx, by, radius)
  return abs(px - bx) < radius AND abs(py - by) < radius
```

#### Rendering Pipeline
1. Background color
2. Path guide dots
3. Ball chain (back to front)
4. Flying shot ball
5. Shooter at base
6. Aim indicator
7. Platform graphics

### Random Number Generation
Linear Feedback Shift Register (LFSR) for pseudo-random ball colors:
```vhdl
x(30 downto 0) & (x(0) xnor x(1) xnor x(21) xnor x(31))
```

### Timing Analysis
- **System Clock**: 50 MHz (20ns period)
- **VGA Pixel Clock**: 25 MHz (40ns period)
- **Ball Spawn**: ~1.6 seconds (80M clock cycles)
- **Chain Movement**: ~2 seconds (100M clock cycles) - commented out in current version
- **Shooter Update**: Every frame (~16.7ms @ 60Hz)

## 🌟 Bonus Features

### 1. Special Power Balls
Two types of power-up balls that appear after destroying a certain number of regular balls:

#### Radius Bomb Ball
- **Trigger**: Every 5 balls destroyed
- **Effect**: Destroys all balls within radius of 3 positions
- **Visual**: Distinct color/pattern

#### Line Destruction Ball  
- **Trigger**: Every 10 balls destroyed
- **Effect**: Destroys 6 balls behind the impact point
- **Visual**: Different special indicator

Implementation requires:
```vhdl
- Ball type enumeration (NORMAL, RADIUS_BOMB, LINE_DESTROY)
- Special collision handling logic
- Power-up award tracking
```

### 2. Random Path Generation
Generate a unique closed path at each reset:

```vhdl
-- Use LFSR output to create randomized control points
-- Ensure path remains closed and within screen bounds
-- Interpolate smooth curves between control points
```

**Note:** Current implementation uses fixed oval path. Random generation can be added by modifying `init_path_x/y` functions with LFSR-based offsets.

## 👥 Development Team

**University of Guilan - Computer Engineering Department**  
**Computer-Aided Design Course - Fall 2025**

Instructors:
- Ahmadreza Hosseini
- Mohammad Eisazadeh
- Behraz Fereshteh Saniei
- Mahak Mohammadi
- Pouria Nobakht
- Mehdi Aminian

## 📄 License

This project is an academic assignment for the University of Guilan.  
All rights reserved for educational purposes.

## 🔗 Resources

- [Altera DE0-CV User Manual](https://www.terasic.com.tw/cgi-bin/page/archive.pl?No=921)
- [VGA Timing Specifications](http://tinyvga.com/vga-timing/640x480@60Hz)
- [VHDL Tutorial](https://www.nandland.com/)
- [Quartus Prime Documentation](https://www.intel.com/content/www/us/en/software/programmable/quartus-prime/overview.html)

## 📝 Notes

### Important Reminders
1. **All team members** must understand all parts of the project
2. **No excuse** for "not knowing because of division of labor"
3. **Do not modify** the main port structure of provided VGA files
4. **Keep** original Pin Assignment configurations
5. **Test thoroughly** before final submission
6. **Both students** must be present for in-person demonstration

### Submission Requirements
- Submit as single ZIP file: `Name1_Name2_CADProject.zip`
- Include all Quartus project folders
- Include project report
- In-person demo required (date TBD: ~January 26)
- Upload to Dropbox before deadline

## 🐛 Troubleshooting

### Common Issues

**VGA display not working:**
- Check VGA cable connection
- Verify monitor supports 640×480 @ 60Hz
- Check pin assignments in `.qsf` file
- Ensure clock is properly divided to 25MHz

**USB Blaster not detected:**
- Install Altera USB Blaster driver
- Try different USB ports
- Check board power switch
- Verify USB cable supports data transfer

**Compilation errors:**
- Check VHDL syntax
- Verify all files are added to project
- Check library declarations
- Review error messages in Messages window

**Game not responding to buttons:**
- Remember buttons are active LOW on DE0-CV
- Check debouncing if buttons are noisy
- Verify pin assignments for KEY ports

## 🎓 Learning Outcomes

By completing this project, students will learn:
- FPGA design flow with Quartus/ISE
- VHDL RTL coding for complex systems
- VGA timing and display interfacing
- Finite state machine design
- Real-time game logic implementation
- Hardware resource optimization
- Clock domain management
- Pin constraint configuration
- FPGA programming and debugging

---

**Good luck and have fun! 🦋🎮**

*For questions or issues, please contact the course instructors.*
