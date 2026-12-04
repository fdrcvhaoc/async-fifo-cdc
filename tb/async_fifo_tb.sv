`timescale 1ns / 1ps

module async_fifo_tb;

    parameter DATA_WIDTH = 8;
    parameter ADDR_WIDTH = 4;
    localparam DEPTH     = 1 << ADDR_WIDTH;

    // Write domain signals
    logic                  wclk;
    logic                  wrst_n;
    logic                  winc;
    logic [DATA_WIDTH-1:0] wdata;
    logic                  wfull;

    // Read domain signals
    logic                  rclk;
    logic                  rrst_n;
    logic                  rinc;
    logic [DATA_WIDTH-1:0] rdata;
    logic                  rempty;

    // Scoreboard reference queue and error counter
    logic [DATA_WIDTH-1:0] ref_queue[$];
    int error_count = 0;

    // Instantiate DUT
    async_fifo #(
        .DATA_WIDTH(DATA_WIDTH),
        .ADDR_WIDTH(ADDR_WIDTH)
    ) dut (
        .wclk   (wclk),
        .wrst_n (wrst_n),
        .winc   (winc),
        .wdata  (wdata),
        .wfull  (wfull),
        .rclk   (rclk),
        .rrst_n (rrst_n),
        .rinc   (rinc),
        .rdata  (rdata),
        .rempty (rempty)
    );

    // Asynchronous clocks: 100 MHz write clock (10 ns), ~77 MHz read clock (13 ns)
    initial wclk = 0;
    always #5.0 wclk = ~wclk;

    initial rclk = 0;
    always #6.5 rclk = ~rclk;

    // Track expected writes into scoreboard
    always @(posedge wclk) begin
        if (wrst_n && winc && !wfull) begin
            ref_queue.push_back(wdata);
        end
    end

    // Verify reads against scoreboard (FWFT: data is valid on rdata when rinc && !rempty)
    always @(posedge rclk) begin
        if (rrst_n && rinc && !rempty) begin
            if (ref_queue.size() == 0) begin
                $error("[%0t] Underflow! Read 0x%0h when reference queue was empty.", $time, rdata);
                error_count++;
            end else begin
                logic [DATA_WIDTH-1:0] expected;
                expected = ref_queue.pop_front();
                if (rdata !== expected) begin
                    $error("[%0t] Data mismatch! Expected 0x%0h, got 0x%0h", $time, expected, rdata);
                    error_count++;
                end
            end
        end
    end

    // Main stimulus sequence
    initial begin
        // Initialize inputs
        wrst_n = 0;
        rrst_n = 0;
        winc   = 0;
        rinc   = 0;
        wdata  = '0;

        // Hold reset for 5 clock cycles
        repeat (5) @(posedge wclk);
        #1;
        wrst_n = 1;
        rrst_n = 1;
        repeat (3) @(posedge rclk);

        // Check 1: Verify reset state flags
        assert (rempty === 1'b1) else begin $error("Reset check failed: rempty should be 1"); error_count++; end
        assert (wfull  === 1'b0) else begin $error("Reset check failed: wfull should be 0"); error_count++; end
        $display("[PASS] Test 1: Reset state verified.");

        // Check 2: Burst write until FIFO is completely full + attempt overflow write
        for (int i = 0; i < DEPTH + 4; i++) begin
            @(posedge wclk);
            #1;
            winc  = 1'b1;
            wdata = 8'hA0 + i[7:0];
        end
        @(posedge wclk);
        #1;
        winc = 1'b0;
        assert (wfull === 1'b1) else begin $error("Full flag check failed: wfull should be 1"); error_count++; end
        $display("[PASS] Test 2: Full flag & overflow protection verified.");

        // Check 3: Burst read until FIFO is completely empty + attempt underflow read
        for (int i = 0; i < DEPTH + 4; i++) begin
            @(posedge rclk);
            #1;
            rinc = 1'b1;
        end
        @(posedge rclk);
        #1;
        rinc = 1'b0;
        assert (rempty === 1'b1) else begin $error("Empty flag check failed: rempty should be 1"); error_count++; end
        $display("[PASS] Test 3: Empty flag & underflow protection verified.");

        // Check 4: Simultaneous randomized read/write stress test across CDC boundary
        fork
            begin
                for (int i = 0; i < 60; i++) begin
                    @(posedge wclk);
                    #1;
                    winc  = $urandom_range(0, 1);
                    wdata = $urandom_range(0, 255);
                end
                @(posedge wclk);
                #1;
                winc = 0;
            end
            begin
                for (int i = 0; i < 60; i++) begin
                    @(posedge rclk);
                    #1;
                    rinc = $urandom_range(0, 1);
                end
                @(posedge rclk);
                #1;
                rinc = 0;
            end
        join

        // Drain any remaining items
        repeat (5) @(posedge rclk);
        while (!rempty) begin
            @(posedge rclk);
            #1;
            rinc = 1'b1;
        end
        @(posedge rclk);
        #1;
        rinc = 1'b0;
        repeat (5) @(posedge rclk);

        if (error_count == 0 && ref_queue.size() == 0)
            $display("=== ALL TESTS PASSED WITH 0 ERRORS ===");
        else
            $display("=== SIMULATION FAILED: %0d errors, %0d unconsumed items ===", error_count, ref_queue.size());

        $finish;
    end

endmodule
