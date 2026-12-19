module uart_rx (
    input wire clk,
    input wire rst,
    input wire uart_rx,
    input wire [15:0] baud_div,
    output reg [7:0] rx_data,
    output reg rx_done,
    output wire rx_busy,
    output reg frame_err
);
    reg [15:0] cnt;
    reg [15:0] TICK_CNT;
    wire cnt_en;
    wire cnt_clr;
    reg data_sync0;
    reg data_sync1;
    reg data_flag;
    reg [7:0] rx_shift;
    reg [1:0] rx_state;
    reg [4:0] bit_cnt;

    reg rx_start_d;
    wire rx_start;

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            data_sync0 <= 1'b1;
            data_sync1 <= 1'b1;
        end
        else begin
            data_sync0 <= uart_rx;
            data_sync1 <= data_sync0;
        end
    end

    always @(posedge clk or negedge rst) begin
        if (!rst) begin
            cnt <= 16'd0;
        end
        else if(cnt_clr) cnt <= 16'd0;
        else if (cnt_en) cnt <= cnt + 1'b1;
    end

    localparam IDLE = 2'd0, START = 2'd1, DATA = 2'd2, STOP = 2'd3;
    assign cnt_clr = (rx_state == IDLE) || ((rx_state == START) && (cnt == (TICK_CNT >> 1) - 1'b1)) ||
                     ((rx_state == DATA) && (cnt == TICK_CNT - 1)) || ((rx_state == STOP) && (cnt == TICK_CNT - 1));
    assign cnt_en = (rx_state != IDLE);
    assign rx_start = (rx_start_d==1)&&(data_sync1==0);
    assign rx_busy = (rx_state != IDLE);
    
    always @(posedge clk or negedge rst) begin
        if(!rst) begin
            TICK_CNT <= 16'd0;
            rx_start_d <= 1'b0;
            rx_shift <= 8'd0;
            rx_state <= IDLE;
            bit_cnt <= 4'd0;
            rx_done <= 1'd0;
            rx_data <= 8'd0;
            frame_err <= 1'b0;
        end
        else begin
            rx_start_d <= data_sync1;
            case (rx_state)
                IDLE:begin
                    frame_err <= 1'b0;
                    rx_done <= 1'b0;
                    if(rx_start) begin
                        TICK_CNT <= baud_div;
                        rx_state <= START;
                        bit_cnt <= 5'd0;
                    end
                end
                /*
                START:begin
                    if(cnt>=TICK_CNT + (TICK_CNT >> 1)) begin
                        rx_state <= DATA;
                        bit_cnt <= 4'd0;
                    end
                end
                */
                START: begin
                    if (cnt == (TICK_CNT >> 1) - 1'b1) begin
                        if (!data_sync1)
                            rx_state <= DATA;
                        else
                            rx_state <= IDLE;
                    end
                end
                DATA:begin
                    if(cnt>=TICK_CNT-1) begin
                        rx_shift[bit_cnt] <= data_sync1;
                        bit_cnt <= bit_cnt + 1'b1;
                        if(bit_cnt==4'd7) begin
                            rx_state <= STOP;
                        end
                    end
                end
                STOP: begin
                    if (cnt == TICK_CNT - 1'b1) begin
                        if (data_sync1) begin
                            rx_data <= rx_shift;
                            rx_done <= 1'b1;
                        end
                        else begin
                            frame_err <= 1'b1;
                        end

                        rx_state <= IDLE;
                    end
                end
/*
                STOP:begin
                    if(cnt == (TICK_CNT >> 1) - 1'b1) begin
                        if(!data_sync1) begin
                            frame_err <= 1'b1;
                            rx_state <= IDLE;
                        end 
                    end
                    if(cnt==TICK_CNT-1 && !frame_err) begin
                        rx_data <= rx_shift;
                        rx_done <= 1'b1;
                        rx_state <= IDLE;
                    end
                end
*/
                default:rx_state <= IDLE;
            endcase
        end
    end
endmodule
