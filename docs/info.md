## How it works

A synchronous byte bridge drives a 32-bit APB UART with independent 16-byte TX and RX FIFOs. Frames use 8 data bits, no parity and one stop bit. The UART runs from the project clock. Configure the divider before use. Keep RX high while idle.

UI[7:0] carries command data. UO[7:0] returns a byte of the last read. Drive UIO0 (RX), UIO2 (VALID) and UIO[5:3] (OP). Leave UIO1 (TX), UIO6 (READY) and UIO7 (ERR) as inputs on the external controller. Only the UART RX signal has a synchronizer. Use a controller synchronous to clk for all bridge commands.

A rising clock edge with VALID and READY high accepts one command. Deassert VALID after that edge. Holding it high repeats the command whenever READY returns. OP 0 loads the low address byte. OP 1 sets the write strobes from UI[7:4] and the upper four address bits from UI[3:0]. OP 2 through 5 load write bytes in little-endian order. OP 6 starts a read and OP 7 starts a write. Wait for READY to return after the two APB phases. ERR then indicates the result until another APB transfer completes.

With VALID low, OP values 0 through 3 select consecutive bytes of the read snapshot, low byte first. Changing the selector does not pop the RX FIFO again.

| Offset | Register | Operation |
|---|---|---|
| 0x00 | Status | Bits 0 through 5 are TX full, TX empty, TX busy, RX full, RX empty and RX busy |
| 0x04 | Data | Write low byte to TX or read one RX byte. Full writes and empty reads set ERR |
| 0x08 | Divider | Set bits 15 through 0 to clocks per bit. Writing 0 or 1 sets ERR |
| 0x0C | Errors | Frame error in bit 0 and RX overrun in bit 1. Write one to clear each flag |

## How to test

Connect TX to RX externally. Hold reset low for eight clock edges with VALID low. Release reset and wait for READY. At 50 MHz use divider 434 for approximately 115200 baud. Each pair below gives OP in decimal and UI in hexadecimal.

1. Program the divider with (0,08) (1,30) (2,B2) (3,01) (7,00).
2. Send 0x55 with (0,04) (1,10) (2,55) (7,00).
3. Wait 5000 clocks, then issue (6,00). After READY returns, check ERR is low and set VALID low and OP to 0. Expect 0x55 on UO.
4. Repeat the read. ERR should now be high because the RX FIFO is empty.

At other clock frequencies, recompute the divider and wait at least one complete frame before reading. Poll status bit 4 until it clears for normal reception.

## External hardware

A clock-synchronous GPIO controller and a loopback jumper are sufficient. A logic-level UART adapter compatible with the board IO voltage can replace the jumper. Do not drive RX from two sources.

