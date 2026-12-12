// One tensor per reset. Hold fused constant throughout a run.
// Independent read/write ports; read data is valid with the accepted request.
module two_layer #(parameter int unsigned N = 256, DEPTH = 3) (
    input logic clk, rst, fused,
    output logic rd_valid, input logic rd_ready, input logic [7:0] rd_data,
    output logic wr_valid, input logic wr_ready, output logic [7:0] wr_data,
    output logic [$clog2(3*N)-1:0] rd_addr, wr_addr,
    output logic done
);
    localparam int CW = $clog2(N+1), AW = $clog2(3*N);
    logic [CW-1:0] reads, writes;
    logic second_pass, space, available;
    logic [7:0] pushed, front;
    // Memory map: input [0,N), intermediate [N,2N), output [2N,3N).
    assign rd_addr = AW'(reads) + (second_pass ? AW'(N) : '0);
    assign wr_addr = AW'(writes) + ((fused || second_pass) ? AW'(2*N) : AW'(N));
    assign rd_valid = !rst && !done && reads < CW'(N) && space;
    assign wr_valid = !rst && available;
    assign pushed = second_pass ? rd_data : (rd_data[7] ? 8'd0 : rd_data);
    assign wr_data = (fused || second_pass) ?
                     (front > 63 ? 8'd127 : front << 1) : front;

    stream_fifo #(.DEPTH(DEPTH)) buffer_i (
        .clk, .rst, .in_valid(rd_valid && rd_ready), .in_ready(space),
        .in_data(pushed), .out_valid(available), .out_ready(wr_ready), .out_data(front)
    );

    always_ff @(posedge clk) begin
        if (rst) begin
            reads <= 0;
            writes <= 0;
            second_pass <= 0;
            done <= 0;
        end else begin
            if (rd_valid && rd_ready) reads <= reads + 1'b1;
            if (wr_valid && wr_ready) begin
                writes <= writes + 1'b1;
                if (writes == CW'(N-1)) begin
                    if (fused || second_pass) done <= 1;
                    else begin
                        second_pass <= 1;
                        reads <= 0;
                        writes <= 0;
                    end
                end
            end
        end
    end
endmodule
