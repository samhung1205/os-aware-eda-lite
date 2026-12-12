module tb #(parameter int N = 256, DEPTH = 3);
    bit clk;
    always #1 clk = !clk;
    logic rst = 1, fused, rd_valid, rd_ready, wr_valid, wr_ready, done;
    logic [7:0] rd_data, wr_data;
    logic [$clog2(3*N)-1:0] rd_addr, wr_addr;
    two_layer #(.N(N), .DEPTH(DEPTH)) dut (.*);

    logic [7:0] mem [3*N];
    int reads [3], writes [3];
    int cycles, mode, stalls, full_cycles, simultaneous;
    // Exercise both memory ports under independent deterministic backpressure.
    assign rd_ready = cycles % 5 != 2;
    assign wr_ready = cycles % 17 >= 8;
    assign rd_data = rd_valid ? mem[rd_addr] : '0;

    initial begin
        if (!$value$plusargs("fused=%d", mode)) $fatal(1, "missing mode");
        fused = mode != 0;
        for (int i=0; i<N; i++) mem[i] = 8'(73*i + 19);
        repeat (2) @(negedge clk);
        rst = 0;
        wait(done);
        @(negedge clk);
        for (int i=0; i<N; i++) begin
            int x, expected;
            x = int'($signed(mem[i]));
            expected = x < 0 ? 0 : (2*x > 127 ? 127 : 2*x);
            if (mem[2*N+i] !== 8'(expected)) $fatal(1, "output mismatch at %d", i);
        end
        if (stalls == 0 || full_cycles == 0 || (DEPTH > 1 && simultaneous == 0))
            $fatal(1, "backpressure coverage missing");
        $display("COUNTS %0d %0d %0d %0d %0d %0d %0d", cycles, reads[0], writes[0],
                 reads[1], writes[1], reads[2], writes[2]);
        $finish;
    end

    assert property (@(posedge clk) disable iff (rst)
        wr_valid && !wr_ready |=> wr_valid && $stable({wr_addr,wr_data}));
    assert property (@(posedge clk) disable iff (rst)
        rd_valid && !rd_ready |=> rd_valid && $stable(rd_addr));

    always @(posedge clk) if (!rst && !done) begin
        int bank;
        cycles <= cycles+1;
        if (cycles > 20*N) $fatal(1, "timeout");
        if (wr_valid && !wr_ready) stalls++;
        if (!dut.space) full_cycles++;
        if (rd_valid && rd_ready && wr_valid && wr_ready) simultaneous++;
        if (rd_valid && rd_ready) begin
            bank = int'(unsigned'(rd_addr))/N;
            if (bank > 1 || int'(unsigned'(rd_addr)) % N != reads[bank])
                $fatal(1, "unexpected read address");
            reads[bank]++;
        end
        if (wr_valid && wr_ready) begin
            bank = int'(unsigned'(wr_addr))/N;
            if (bank < 1 || bank > 2 || int'(unsigned'(wr_addr)) % N != writes[bank])
                $fatal(1, "unexpected write address");
            writes[bank]++;
            mem[wr_addr] <= wr_data;
        end
    end
endmodule
