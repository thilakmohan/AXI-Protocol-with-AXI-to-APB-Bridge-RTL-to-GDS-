`ifndef AXI4_SEQUENCES_SV
`define AXI4_SEQUENCES_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class axi4_base_seq extends uvm_sequence #(axi4_seq_item);
    `uvm_object_utils(axi4_base_seq)

    function new(string name = "axi4_base_seq");
        super.new(name);
    endfunction

    task do_single(
        bit          is_wr,
        logic [31:0] addr,
        logic [31:0] data,
        logic [3:0]  id,
        logic [3:0]  strb = 4'hF,
        int unsigned order = 0,
        logic [2:0]  sz = 3'b010,
        logic [1:0]  brst = 2'b01
    );
        axi4_seq_item req = axi4_seq_item::type_id::create("req");
        start_item(req);
        req.is_write     = is_wr;
        req.addr         = addr;
        req.id           = id;
        req.len          = 8'd0;
        req.size         = sz;
        req.burst        = brst;
        req.aw_w_order   = order;
        req.bready_delay = 0;
        req.rready_delay = 0;
        req.alloc_beats(1);
        req.wdata[0]     = data;
        req.wstrb[0]     = strb;
        finish_item(req);
    endtask
endclass

// ---------------------------------------------------------
// 1. Directed all-6-slaves register & byte-strobe sequence
// ---------------------------------------------------------
class axi4_directed_all_slaves_seq extends axi4_base_seq;
    `uvm_object_utils(axi4_directed_all_slaves_seq)

    function new(string name = "axi4_directed_all_slaves_seq");
        super.new(name);
    endfunction

    task body();
        // UART
        do_single(1, 32'h0000_0004, 32'h0000_0020, 4'h1);
        do_single(0, 32'h0000_0004, 32'h0,         4'h1);
        // SPI
        do_single(1, 32'h0001_0004, 32'h0000_0008, 4'h2);
        do_single(0, 32'h0001_0004, 32'h0,         4'h2);
        do_single(1, 32'h0001_0014, 32'h0000_0001, 4'h3);
        do_single(0, 32'h0001_0014, 32'h0,         4'h3);
        // I2C
        do_single(1, 32'h0002_0004, 32'h0000_0055, 4'h4);
        do_single(0, 32'h0002_0004, 32'h0,         4'h4);
        do_single(1, 32'h0002_0010, 32'h0000_0012, 4'h5);
        do_single(0, 32'h0002_0010, 32'h0,         4'h5);
        // GPIO + byte strobes
        do_single(1, 32'h0003_0000, 32'h1122_3344, 4'h6, 4'b1111, 1);
        do_single(1, 32'h0003_0000, 32'h00AA_0000, 4'h6, 4'b0100, 2);
        do_single(0, 32'h0003_0000, 32'h0,         4'h6);
        do_single(1, 32'h0003_0004, 32'hA5A5_5A5A, 4'h7);
        do_single(0, 32'h0003_0004, 32'h0,         4'h7);
        // TIMER
        do_single(1, 32'h0004_0004, 32'h1234_5678, 4'h8);
        do_single(1, 32'h0004_0004, 32'h0000_BB00, 4'h8, 4'b0010, 1);
        do_single(0, 32'h0004_0004, 32'h0,         4'h8);
        do_single(1, 32'h0004_0010, 32'h0000_0001, 4'h9);
        do_single(0, 32'h0004_0010, 32'h0,         4'h9);
        // PWM
        do_single(1, 32'h0005_0004, 32'h0000_0100, 4'hA);
        do_single(0, 32'h0005_0004, 32'h0,         4'hA);
        do_single(1, 32'h0005_0008, 32'h0000_0080, 4'hB);
        do_single(0, 32'h0005_0008, 32'h0,         4'hB);
    endtask
endclass

// ---------------------------------------------------------
// 2. Multi-beat INCR & FIXED burst sequence
// ---------------------------------------------------------
class axi4_burst_seq extends axi4_base_seq;
    `uvm_object_utils(axi4_burst_seq)

    function new(string name = "axi4_burst_seq");
        super.new(name);
    endfunction

    task do_burst(
        bit          is_wr,
        logic [31:0] addr,
        logic [7:0]  len,
        logic [1:0]  brst,
        logic [3:0]  id,
        logic [31:0] base_val
    );
        axi4_seq_item req = axi4_seq_item::type_id::create("burst_req");
        start_item(req);
        req.is_write     = is_wr;
        req.addr         = addr;
        req.id           = id;
        req.len          = len;
        req.size         = 3'b010;
        req.burst        = brst;
        req.aw_w_order   = 0;
        req.bready_delay = 1;
        req.rready_delay = 1;
        req.alloc_beats(len + 1);
        for (int i = 0; i <= len; i++) begin
            req.wdata[i] = base_val + i * 32'h10;
            req.wstrb[i] = 4'hF;
        end
        finish_item(req);
    endtask

    task body();
        // 3-beat INCR write & read on PWM (CTRL=0, PERIOD, DUTY)
        axi4_seq_item req = axi4_seq_item::type_id::create("pwm_incr_wr");
        start_item(req);
        req.is_write = 1; req.addr = 32'h0005_0000; req.id = 4'hE;
        req.len = 8'd2; req.size = 3'b010; req.burst = 2'b01;
        req.aw_w_order = 0; req.bready_delay = 1; req.rready_delay = 0;
        req.alloc_beats(3);
        req.wdata[0] = 32'h0000_0000; req.wstrb[0] = 4'hF;
        req.wdata[1] = 32'h0000_0200; req.wstrb[1] = 4'hF;
        req.wdata[2] = 32'h0000_0080; req.wstrb[2] = 4'hF;
        finish_item(req);

        do_burst(0, 32'h0005_0000, 8'd2, 2'b01, 4'hE, 0);

        // 2-beat INCR write & read on GPIO (DIR, OUT)
        do_burst(1, 32'h0003_0000, 8'd1, 2'b01, 4'h4, 32'h1234_0000);
        do_burst(0, 32'h0003_0000, 8'd1, 2'b01, 4'h4, 0);

        // 4-beat FIXED write & read on TIMER LOAD
        do_burst(1, 32'h0004_0004, 8'd3, 2'b00, 4'h9, 32'h1000_0000);
        do_burst(0, 32'h0004_0004, 8'd3, 2'b00, 4'h9, 0);

        // 2-beat WRAP write & read on GPIO (0x04 -> wraps to 0x00)
        do_burst(1, 32'h0003_0004, 8'd1, 2'b10, 4'hD, 32'hA5A5_0000);
        do_burst(0, 32'h0003_0004, 8'd1, 2'b10, 4'hD, 0);
    endtask
endclass

// ---------------------------------------------------------
// 3. Error & PSLVERR injection sequence across all 6 slaves
// ---------------------------------------------------------
class axi4_error_seq extends axi4_base_seq;
    `uvm_object_utils(axi4_error_seq)

    function new(string name = "axi4_error_seq");
        super.new(name);
    endfunction

    task body();
        axi4_seq_item req;
        // Unmapped address write & read
        do_single(1, 32'h0006_0000, 32'hDEAD_BEEF, 4'h1);
        do_single(0, 32'h0006_0000, 32'h0,         4'h1);
        do_single(1, 32'h1000_0000, 32'hCAFE_BABE, 4'h2);
        do_single(0, 32'h1000_0000, 32'h0,         4'h2);

        // Peripheral PSLVERR checks (all 6 slaves)
        do_single(1, 32'h0000_0004, 32'h0000_0000, 4'h3); // UART zero BAUD_DIV
        do_single(0, 32'h0000_00FC, 32'h0,         4'h3); // UART invalid read
        do_single(1, 32'h0001_0004, 32'h0000_0000, 4'h4); // SPI zero CLKDIV
        do_single(0, 32'h0001_00FC, 32'h0,         4'h4); // SPI invalid read
        do_single(1, 32'h0002_0004, 32'h0000_0080, 4'h5); // I2C bad slave addr
        do_single(0, 32'h0002_00FC, 32'h0,         4'h5); // I2C invalid read
        do_single(1, 32'h0003_0008, 32'h1234_5678, 4'h6); // GPIO write RO IN
        do_single(0, 32'h0003_00FC, 32'h0,         4'h6); // GPIO invalid read
        do_single(1, 32'h0004_0008, 32'h1234_5678, 4'h7); // TIMER write RO COUNT
        do_single(0, 32'h0004_00FC, 32'h0,         4'h7); // TIMER invalid read
        do_single(1, 32'h0005_000C, 32'h1234_5678, 4'h8); // PWM write RO COUNT
        do_single(0, 32'h0005_00FC, 32'h0,         4'h8); // PWM invalid read

        // Unsupported AXI4 format: unaligned, bad size, WRAP burst
        do_single(1, 32'h0003_0002, 32'h1111_2222, 4'h9, 4'hF, 0, 3'b010, 2'b01);
        do_single(0, 32'h0003_0000, 32'h0,         4'hA, 4'hF, 0, 3'b001, 2'b01);

        req = axi4_seq_item::type_id::create("res_burst_wr");
        start_item(req);
        req.is_write = 1; req.addr = 32'h0003_0000; req.id = 4'hB;
        req.len = 8'd1; req.size = 3'b010; req.burst = 2'b11; // reserved burst
        req.alloc_beats(2);
        req.wdata[0] = 32'hAAAA_BBBB; req.wstrb[0] = 4'hF;
        req.wdata[1] = 32'hCCCC_DDDD; req.wstrb[1] = 4'hF;
        finish_item(req);

        req = axi4_seq_item::type_id::create("bad_wrap_len_rd");
        start_item(req);
        req.is_write = 0; req.addr = 32'h0003_0000; req.id = 4'hC;
        req.len = 8'd2; req.size = 3'b010; req.burst = 2'b10; // invalid WRAP len=3 beats
        req.alloc_beats(3);
        finish_item(req);
    endtask
endclass

// ---------------------------------------------------------
// 4. Constrained-random stress sequence using $urandom
// ---------------------------------------------------------
class axi4_rand_rw_seq extends axi4_base_seq;
    `uvm_object_utils(axi4_rand_rw_seq)

    int unsigned num_txns = 100;

    function new(string name = "axi4_rand_rw_seq");
        super.new(name);
    endfunction

    task body();
        axi4_seq_item req;
        logic [3:0]  slave_sel;
        logic [7:0]  reg_off;
        int unsigned len_sel;
        int unsigned off_sel;
        logic [3:0]  valid_strb;

        for (int i = 0; i < num_txns; i++) begin
            req = axi4_seq_item::type_id::create($sformatf("rand_req_%0d", i));
            start_item(req);

            req.is_write     = $urandom_range(0, 1);
            req.id           = $urandom_range(0, 15);
            req.size         = 3'b010;
            req.aw_w_order   = $urandom_range(0, 2);
            req.bready_delay = $urandom_range(0, 2);
            req.rready_delay = $urandom_range(0, 2);

            slave_sel = $urandom_range(0, 6); // 0..5 valid, 6 unmapped
            off_sel   = $urandom_range(0, 6);
            reg_off   = (off_sel == 6) ? 8'hFC : (off_sel * 8'h04);

            // Multi-beat FIXED bursts on safe static registers (~25% of txns)
            if ($urandom_range(0, 3) == 0 && slave_sel inside {4'h3, 4'h4, 4'h5}) begin
                len_sel   = $urandom_range(1, 2);
                reg_off   = 8'h04;
                req.burst = 2'b00;
            end else begin
                len_sel   = 0;
                req.burst = ($urandom_range(0, 1) == 0) ? 2'b00 : 2'b01;
            end

            req.len  = len_sel;
            req.addr = {12'h000, slave_sel, 8'h00, reg_off};
            req.alloc_beats(len_sel + 1);

            for (int b = 0; b <= len_sel; b++) begin
                req.wdata[b] = $urandom();
                valid_strb   = $urandom_range(1, 15);
                req.wstrb[b] = valid_strb;

                // Keep serial/timer/pwm enables off so scoreboard stays cycle-independent
                if (req.is_write && slave_sel inside {4'h0, 4'h1, 4'h2, 4'h4, 4'h5} && reg_off == 8'h00)
                    req.wdata[b][2:0] = 3'b000;

                // Keep dividers small & occasionally zero to exercise PSLVERR
                if (req.is_write && ((slave_sel == 4'h0 && reg_off == 8'h04) ||
                                     (slave_sel == 4'h1 && reg_off == 8'h04) ||
                                     (slave_sel == 4'h2 && reg_off == 8'h10)))
                    req.wdata[b][15:0] = $urandom_range(0, 32);
            end

            finish_item(req);
        end
    endtask
endclass

`endif
