module test_addr_decode;

    reg  [31:0] addr;
    wire [5:0]  slave_sel;
    wire        decode_error;

    integer errors;

    axi4_addr_decode dut (.addr(addr),.slave_sel(slave_sel),.decode_error(decode_error));

    task check_address;
        input [31:0] test_addr;
        input [5:0]  expected_sel;
        input        expected_error;

        begin
            addr = test_addr;
            #10;

            if ((slave_sel !== expected_sel) ||(decode_error !== expected_error)) 
                begin
                    $display("FAIL: addr=%h sel=%b error=%b",addr, slave_sel, decode_error);
                    $display("Expected: sel=%b error=%b",expected_sel, expected_error);
                    errors = errors + 1;
                end
            else 
                begin
                    $display("PASS: addr=%h sel=%b error=%b",addr, slave_sel, decode_error);
                end
        end
    endtask

    initial begin
        errors = 0;
        addr   = 32'b0;

        $display("================================");
        $display(" AXI ADDRESS DECODER TEST");
        $display("================================");

        check_address(32'h00000000, 6'b000001, 1'b0);
        check_address(32'h0000FFFF, 6'b000001, 1'b0);

        check_address(32'h00010000, 6'b000010, 1'b0);
        check_address(32'h00020010, 6'b000100, 1'b0);
        check_address(32'h00030020, 6'b001000, 1'b0);
        check_address(32'h00040030, 6'b010000, 1'b0);
        check_address(32'h00050040, 6'b100000, 1'b0);

        check_address(32'h00060000, 6'b000000, 1'b1);
        check_address(32'h00100000, 6'b000000, 1'b1);
        check_address(32'h10000000, 6'b000000, 1'b1);

        $display("--------------------------------");

        if (errors == 0)
            $display("ALL ADDRESS DECODER TESTS PASSED");
        else
            $display("TEST FAILED: %0d errors", errors);

        $finish;
    end

endmodule
