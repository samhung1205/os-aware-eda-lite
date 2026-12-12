// Registered, single-clock byte FIFO. DEPTH >= 1, including non-powers of two.
module stream_fifo #(parameter int unsigned DEPTH = 3) (
    input logic clk, rst,
    input logic in_valid, output logic in_ready, input logic [7:0] in_data,
    output logic out_valid, input logic out_ready, output logic [7:0] out_data
);
    localparam int PW = DEPTH > 1 ? $clog2(DEPTH) : 1;
    localparam int CW = $clog2(DEPTH + 1);
    logic [7:0] storage [DEPTH];
    logic [PW-1:0] head, tail;
    logic [CW-1:0] count;
    assign out_valid = count != 0;
    assign in_ready = count < CW'(DEPTH);
    assign out_data = storage[head];
    wire push = in_valid && in_ready;
    wire pop = out_valid && out_ready;

    always_ff @(posedge clk) begin
        if (rst) begin
            head <= 0;
            tail <= 0;
            count <= 0;
        end else begin
            if (push) begin
                storage[tail] <= in_data;
                tail <= tail == PW'(DEPTH-1) ? '0 : tail + 1'b1;
            end
            if (pop)
                head <= head == PW'(DEPTH-1) ? '0 : head + 1'b1;
            case ({push, pop})
                2'b10: count <= count + 1'b1;
                2'b01: count <= count - 1'b1;
                default: ;
            endcase
        end
    end
endmodule
