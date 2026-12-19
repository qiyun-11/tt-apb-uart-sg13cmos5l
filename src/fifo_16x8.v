module fifo_16x8 (
    input  wire       clk,
    input  wire       rst_n,
    input  wire       wrreq,
    input  wire [7:0] data,
    input  wire       rdreq,
    output wire [7:0] q,
    output wire       empty,
    output wire       full,
    output wire [4:0] usedw
);

    localparam DEPTH = 16;
    localparam AW    = 4;                 // 地址位宽 = log2(DEPTH)

    reg [7:0]  mem [0:DEPTH-1];           // 存储体：16 个 8 位字
    reg [AW:0] wr_ptr, rd_ptr;            // 指针：比地址多一位 wrap

    assign empty = (wr_ptr == rd_ptr);
    assign full  = (wr_ptr[AW-1:0] == rd_ptr[AW-1:0]) && (wr_ptr[AW] != rd_ptr[AW]);
    assign q     = mem[rd_ptr[AW-1:0]];   // 组合读 = show-ahead
    assign usedw = wr_ptr - rd_ptr;       // 5 位减法，满时为 16

    // 写：只在非满时写
    always @(posedge clk) begin
        if (wrreq && !full)
            mem[wr_ptr[AW-1:0]] <= data;
    end

    // 指针：复位只清指针，不动存储体 → 才能综合成 RAM
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wr_ptr <= {(AW+1){1'b0}};
            rd_ptr <= {(AW+1){1'b0}};
        end
        else begin
            if (wrreq && !full)  wr_ptr <= wr_ptr + 1'b1;
            if (rdreq && !empty) rd_ptr <= rd_ptr + 1'b1;
        end
    end

endmodule
