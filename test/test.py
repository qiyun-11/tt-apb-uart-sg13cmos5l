"""Black-box tests for both RTL and the Tiny Tapeout gate netlist."""
import cocotb
from cocotb.clock import Clock
from cocotb.triggers import FallingEdge, ClockCycles, Timer


@cocotb.test(timeout_time=2, timeout_unit="ms")
async def apb_uart(dut):
    dut.ena.value = 0
    dut.rst_n.value = 0
    dut.ui_in.value = 0
    dut.uio_in.value = 1
    cocotb.start_soon(Clock(dut.clk, 20, unit="ns").start())
    await ClockCycles(dut.clk, 8)
    await FallingEdge(dut.clk)
    assert int(dut.uio_oe.value) == 0
    dut.ena.value = 1
    dut.rst_n.value = 1
    mode = 3

    async def cmd(op, data=0, err=False):
        await FallingEdge(dut.clk)
        assert int(dut.uio_oe.value) == 0xC2
        assert int(dut.uio_out.value) & 64
        dut.ui_in.value = data
        dut.uio_in.value = (op << 3) | 4 | mode
        await FallingEdge(dut.clk)
        dut.uio_in.value = mode
        if op >= 6:
            for _ in range(2):
                assert not int(dut.uio_out.value) & 64
                await FallingEdge(dut.clk)
            assert int(dut.uio_out.value) & 64
            assert bool(int(dut.uio_out.value) & 128) == err
        return int(dut.uo_out.value)

    async def put(byte):
        await cmd(2, byte)
        await cmd(7)

    await cmd(0, 16)
    await cmd(6, err=True)
    await cmd(0, 8)
    await cmd(1, 0x30)
    await cmd(2, 1)
    await cmd(7, err=True)
    await cmd(3, 1)
    await put(0xB2)
    assert await cmd(6) == 0xB2
    dut.uio_in.value = 8 | mode
    await Timer(4, unit="ns")
    assert int(dut.uo_out.value) == 1
    await cmd(0, 4)
    await cmd(1, 0x10)
    await put(0x55)
    await ClockCycles(dut.clk, 5000)
    assert await cmd(6) == 0x55
    await cmd(6, err=True)
    await cmd(0, 8)
    await cmd(1, 0x30)
    await cmd(3, 0)
    await put(32)
    await cmd(0, 4)
    await cmd(1, 0x10)
    for group in range(3):
        payload = [((8*group+i)*73+35) & 255 for i in range(8)]
        for byte in payload:
            await put(byte)
        await ClockCycles(dut.clk, 3000)
        for byte in payload:
            assert await cmd(6) == byte
        await cmd(6, err=True)

    # Drive an independent 8N1 sender and check the received byte.
    mode = 1
    dut.uio_in.value = mode
    await ClockCycles(dut.clk, 50)
    for bit in [0] + [(0xA6 >> i) & 1 for i in range(8)] + [1, 1]:
        await FallingEdge(dut.clk)
        dut.uio_in.value = bit
        await ClockCycles(dut.clk, 32)
    assert await cmd(6) == 0xA6
    await cmd(6, err=True)
    await cmd(0, 0)
    assert (await cmd(6)) & 0x3F == 0x12

    await cmd(7, err=True)  # read-only status

    async def frame(byte, stop=1):
        for bit in [0] + [(byte >> i) & 1 for i in range(8)] + [stop, 1]:
            await FallingEdge(dut.clk)
            dut.uio_in.value = bit
            await ClockCycles(dut.clk, 32)

    await frame(0, stop=0)
    await cmd(0, 12)
    assert await cmd(6) == 1
    await put(1)
    assert await cmd(6) == 0
    for i in range(17):
        await frame(i)
    await cmd(0, 0)
    assert (await cmd(6)) & 8
    await cmd(0, 12)
    assert await cmd(6) == 2
    await put(2)
    assert await cmd(6) == 0
    await cmd(0, 4)
    for i in range(16):
        assert await cmd(6) == i
    await cmd(6, err=True)
