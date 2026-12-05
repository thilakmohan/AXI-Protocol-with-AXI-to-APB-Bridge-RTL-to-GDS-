
`timescale 1ns/1ps

module test_axi4_rr_arbiter;

    reg clk;
    reg resetn;

    reg  [2:0] req;
    reg        grant_done;
    wire [2:0] grant;

    integer errors;

    axi4_rr_arbiter dut (
        .clk        (clk),
        .resetn     (resetn),
        .req        (req),
        .grant_done (grant_done),
        .grant      (grant)
    );

    // 100 MHz clock: 10 ns period
    initial clk = 1'b0;
    always #5 clk = ~clk;

    task check_grant;
        input [2:0] expected_grant;
        begin
            #1;

            if (grant !== expected_grant) begin
                $display("FAIL: grant=%b expected=%b time=%0t",grant, expected_grant, $time);
                errors = errors + 1;
            end
            else begin
                $display("PASS: grant=%b time=%0t",grant, $time);
            end
        end
    endtask

    task wait_for_grant;
        input [2:0] expected_grant;
        begin
            wait(grant === expected_grant);
            check_grant(expected_grant);
        end
    endtask

    task accept_current_grant;
        begin
            @(negedge clk);
            grant_done = 1'b1;

            @(negedge clk);
            grant_done = 1'b0;
        end
    endtask

    initial begin
        errors     = 0;
        resetn     = 1'b0;
        req        = 3'b000;
        grant_done = 1'b0;

        $display("====================================");
        $display(" AXI ROUND-ROBIN ARBITER TEST");
        $display("====================================");

        // Apply reset
        #12;
        resetn = 1'b1;

        // TEST 1: M0 gets the first grant
        req = 3'b001;
        wait_for_grant(3'b001);

        // TEST 2: Grant stays stable while waiting
        req = 3'b111;

        repeat (2) begin
            @(posedge clk);
            check_grant(3'b001);
        end

        // TEST 3: Next grant goes to M1
        accept_current_grant();
        wait_for_grant(3'b010);

        // TEST 4: Next grant goes to M2
        accept_current_grant();
        wait_for_grant(3'b100);

        // TEST 5: Priority wraps back to M0
        accept_current_grant();
        wait_for_grant(3'b001);

        // TEST 6: No requests means no grant
        req = 3'b000;
        accept_current_grant();

        repeat (2) begin
            @(posedge clk);
            check_grant(3'b000);
        end

        $display("------------------------------------");

        if (errors == 0)
            $display("ALL ARBITER TESTS PASSED");
        else
            $display("ARBITER TEST FAILED: %0d errors", errors);

        $finish;
    end

    // Timeout protection
    initial begin
        #1000;
        $display("ERROR: Testbench timeout");
        $finish;
    end

endmodule
