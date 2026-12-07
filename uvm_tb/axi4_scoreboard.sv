`ifndef AXI4_SCOREBOARD_SV
`define AXI4_SCOREBOARD_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class axi4_scoreboard extends uvm_scoreboard;
    `uvm_component_utils(axi4_scoreboard)

    uvm_analysis_imp #(axi4_seq_item, axi4_scoreboard) item_export;

    int unsigned total_txns;
    int unsigned passed_txns;
    int unsigned failed_txns;
    int unsigned write_txns;
    int unsigned read_txns;
    int unsigned total_beats;

    // Golden reference register state
    logic [2:0]  uart_ctrl;
    logic [15:0] uart_baud;
    logic [2:0]  spi_ctrl;
    logic [15:0] spi_clkdiv;
    logic        spi_cs;
    logic        i2c_ctrl;
    logic [6:0]  i2c_saddr;
    logic [7:0]  i2c_txdata;
    logic [15:0] i2c_clkdiv;
    logic [31:0] gpio_dir;
    logic [31:0] gpio_out;
    logic [31:0] gpio_irq_en;
    logic [1:0]  timer_ctrl;
    logic [31:0] timer_load;
    logic        timer_irq_en;
    logic        pwm_ctrl;
    logic [31:0] pwm_period;
    logic [31:0] pwm_duty;

    function new(string name = "axi4_scoreboard", uvm_component parent = null);
        super.new(name, parent);
        item_export = new("item_export", this);
        reset_model();
    endfunction

    function void reset_model();
        uart_ctrl    = 3'b0;
        uart_baud    = 16'd16;
        spi_ctrl     = 3'b0;
        spi_clkdiv   = 16'd4;
        spi_cs       = 1'b0;
        i2c_ctrl     = 1'b0;
        i2c_saddr    = 7'h42;
        i2c_txdata   = 8'b0;
        i2c_clkdiv   = 16'd4;
        gpio_dir     = 32'b0;
        gpio_out     = 32'b0;
        gpio_irq_en  = 32'b0;
        timer_ctrl   = 2'b0;
        timer_load   = 32'b0;
        timer_irq_en = 1'b0;
        pwm_ctrl     = 1'b0;
        pwm_period   = 32'b0;
        pwm_duty     = 32'b0;
    endfunction

    function logic [31:0] apply_strb(logic [31:0] old_val, logic [31:0] new_val, logic [3:0] strb);
        logic [31:0] mask;
        mask = {{8{strb[3]}}, {8{strb[2]}}, {8{strb[1]}}, {8{strb[0]}}};
        return (old_val & ~mask) | (new_val & mask);
    endfunction

    function void eval_beat(
        input  bit          is_write,
        input  logic [31:0] addr,
        input  logic [31:0] wdata,
        input  logic [3:0]  wstrb,
        output logic [1:0]  exp_resp,
        output bit          check_rdata,
        output logic [31:0] exp_rdata
    );
        logic [3:0] slave_id;
        logic [7:0] reg_off;
        exp_resp    = 2'b00;
        check_rdata = 1'b0;
        exp_rdata   = 32'b0;

        if (addr[31:20] != 12'h000 || addr[19:16] > 4'h5) begin
            exp_resp = 2'b10; // SLVERR
            return;
        end

        slave_id = addr[19:16];
        reg_off  = addr[7:0];

        case (slave_id)
            4'h0: begin // UART
                if (is_write) begin
                    case (reg_off)
                        8'h00: if (wstrb[0]) uart_ctrl = wdata[2:0];
                        8'h04: begin
                            if (wstrb[0] || wstrb[1]) begin
                                if (wdata[15:0] == 16'd0) exp_resp = 2'b10;
                                else uart_baud = wdata[15:0];
                            end
                        end
                        8'h0C: if (wstrb[0] && !(uart_ctrl[0] && uart_ctrl[1])) exp_resp = 2'b10;
                        8'h08, 8'h10: exp_resp = 2'b10;
                        default:      exp_resp = 2'b10;
                    endcase
                end else begin
                    case (reg_off)
                        8'h00: begin check_rdata = 1'b1; exp_rdata = {29'b0, uart_ctrl}; end
                        8'h04: begin check_rdata = 1'b1; exp_rdata = {16'b0, uart_baud}; end
                        8'h08, 8'h0C, 8'h10: begin end
                        default: exp_resp = 2'b10;
                    endcase
                end
            end

            4'h1: begin // SPI
                if (is_write) begin
                    case (reg_off)
                        8'h00: if (wstrb[0]) spi_ctrl = wdata[2:0];
                        8'h04: begin
                            if (wstrb[0] || wstrb[1]) begin
                                if (wdata[15:0] == 16'd0) exp_resp = 2'b10;
                                else spi_clkdiv = wdata[15:0];
                            end
                        end
                        8'h0C: if (wstrb[0] && (!spi_ctrl[0] || !spi_cs)) exp_resp = 2'b10;
                        8'h14: if (wstrb[0]) spi_cs = wdata[0];
                        8'h08, 8'h10: exp_resp = 2'b10;
                        default:      exp_resp = 2'b10;
                    endcase
                end else begin
                    case (reg_off)
                        8'h00: begin check_rdata = 1'b1; exp_rdata = {29'b0, spi_ctrl}; end
                        8'h04: begin check_rdata = 1'b1; exp_rdata = {16'b0, spi_clkdiv}; end
                        8'h14: begin check_rdata = 1'b1; exp_rdata = {31'b0, spi_cs}; end
                        8'h08, 8'h0C, 8'h10: begin end
                        default: exp_resp = 2'b10;
                    endcase
                end
            end

            4'h2: begin // I2C
                if (is_write) begin
                    case (reg_off)
                        8'h00: if (wstrb[0]) i2c_ctrl = wdata[0];
                        8'h04: begin
                            if (wstrb[0]) begin
                                if (wdata[7:0] > 8'h7F) exp_resp = 2'b10;
                                else i2c_saddr = wdata[6:0];
                            end
                        end
                        8'h08: begin
                            if (wstrb[0]) begin
                                if (!i2c_ctrl) exp_resp = 2'b10;
                                else i2c_txdata = wdata[7:0];
                            end
                        end
                        8'h10: begin
                            if (wstrb[0] || wstrb[1]) begin
                                if (wdata[15:0] == 16'd0) exp_resp = 2'b10;
                                else i2c_clkdiv = wdata[15:0];
                            end
                        end
                        8'h0C:   exp_resp = 2'b10;
                        default: exp_resp = 2'b10;
                    endcase
                end else begin
                    case (reg_off)
                        8'h00: begin check_rdata = 1'b1; exp_rdata = {31'b0, i2c_ctrl}; end
                        8'h04: begin check_rdata = 1'b1; exp_rdata = {25'b0, i2c_saddr}; end
                        8'h08: begin check_rdata = 1'b1; exp_rdata = {24'b0, i2c_txdata}; end
                        8'h10: begin check_rdata = 1'b1; exp_rdata = {16'b0, i2c_clkdiv}; end
                        8'h0C: begin end
                        default: exp_resp = 2'b10;
                    endcase
                end
            end

            4'h3: begin // GPIO
                if (is_write) begin
                    case (reg_off)
                        8'h00: gpio_dir    = apply_strb(gpio_dir,    wdata, wstrb);
                        8'h04: gpio_out    = apply_strb(gpio_out,    wdata, wstrb);
                        8'h0C: gpio_irq_en = apply_strb(gpio_irq_en, wdata, wstrb);
                        8'h10: begin end // W1C
                        default: exp_resp = 2'b10;
                    endcase
                end else begin
                    case (reg_off)
                        8'h00: begin check_rdata = 1'b1; exp_rdata = gpio_dir; end
                        8'h04: begin check_rdata = 1'b1; exp_rdata = gpio_out; end
                        8'h0C: begin check_rdata = 1'b1; exp_rdata = gpio_irq_en; end
                        8'h08, 8'h10: begin end
                        default: exp_resp = 2'b10;
                    endcase
                end
            end

            4'h4: begin // TIMER
                if (is_write) begin
                    case (reg_off)
                        8'h00: if (wstrb[0]) timer_ctrl = wdata[1:0];
                        8'h04: timer_load = apply_strb(timer_load, wdata, wstrb);
                        8'h0C: begin end // W1C
                        8'h10: if (wstrb[0]) timer_irq_en = wdata[0];
                        default: exp_resp = 2'b10;
                    endcase
                end else begin
                    case (reg_off)
                        8'h04: begin check_rdata = 1'b1; exp_rdata = timer_load; end
                        8'h10: begin check_rdata = 1'b1; exp_rdata = {31'b0, timer_irq_en}; end
                        8'h00, 8'h08, 8'h0C: begin end
                        default: exp_resp = 2'b10;
                    endcase
                end
            end

            4'h5: begin // PWM
                if (is_write) begin
                    case (reg_off)
                        8'h00: if (wstrb[0]) pwm_ctrl = wdata[0];
                        8'h04: pwm_period = apply_strb(pwm_period, wdata, wstrb);
                        8'h08: pwm_duty   = apply_strb(pwm_duty,   wdata, wstrb);
                        default: exp_resp = 2'b10;
                    endcase
                end else begin
                    case (reg_off)
                        8'h00: begin check_rdata = 1'b1; exp_rdata = {31'b0, pwm_ctrl}; end
                        8'h04: begin check_rdata = 1'b1; exp_rdata = pwm_period; end
                        8'h08: begin check_rdata = 1'b1; exp_rdata = pwm_duty; end
                        8'h10: begin check_rdata = 1'b1; exp_rdata = {31'b0, pwm_ctrl}; end
                        8'h0C: begin end
                        default: exp_resp = 2'b10;
                    endcase
                end
            end
        endcase
    endfunction

    function logic [31:0] next_burst_addr(logic [31:0] cur_addr, logic [1:0] burst_type, logic [7:0] burst_len);
        logic [31:0] wrap_mask;
        case (burst_type)
            2'b00: return cur_addr;
            2'b01: return cur_addr + 32'd4;
            2'b10: begin
                wrap_mask = {26'b0, burst_len[3:0], 2'b11};
                return (cur_addr & ~wrap_mask) | ((cur_addr + 32'd4) & wrap_mask);
            end
            default: return cur_addr;
        endcase
    endfunction

    function bit is_valid_burst(logic [1:0] burst_type, logic [7:0] burst_len);
        if (burst_type == 2'b11) return 1'b0;
        if (burst_type == 2'b10)
            return (burst_len == 8'd1) || (burst_len == 8'd3) ||
                   (burst_len == 8'd7) || (burst_len == 8'd15);
        return 1'b1;
    endfunction

    function void write(axi4_seq_item tr);
        bit ok;
        logic [1:0]  exp_bresp;
        logic [1:0]  beat_resp;
        logic [31:0] beat_addr;
        logic [31:0] exp_rdata;
        bit          check_rdata;
        bit          bad_axi_fmt;

        ok = 1'b1;
        total_txns++;
        total_beats += (tr.len + 1);
        bad_axi_fmt = (tr.size != 3'b010) || (tr.addr[1:0] != 2'b00) || !is_valid_burst(tr.burst, tr.len);

        if (tr.is_write) begin
            write_txns++;
            if (tr.bid !== tr.id) begin
                `uvm_error("SCB_BID", $sformatf("M%0d BID mismatch: exp=%h act=%h", tr.master_id, tr.id, tr.bid))
                ok = 1'b0;
            end

            if (bad_axi_fmt) begin
                exp_bresp = 2'b10;
            end else begin
                exp_bresp = 2'b00;
                beat_addr = tr.addr;
                for (int i = 0; i <= tr.len; i++) begin
                    eval_beat(1'b1, beat_addr, tr.wdata[i], tr.wstrb[i], beat_resp, check_rdata, exp_rdata);
                    if (beat_resp == 2'b10) exp_bresp = 2'b10;
                    beat_addr = next_burst_addr(beat_addr, tr.burst, tr.len);
                end
            end

            if (tr.bresp !== exp_bresp) begin
                `uvm_error("SCB_BRESP", $sformatf("M%0d WR addr=%h len=%0d BRESP mismatch: exp=%b act=%b",
                           tr.master_id, tr.addr, tr.len, exp_bresp, tr.bresp))
                ok = 1'b0;
            end
        end else begin
            read_txns++;
            if (tr.rid !== tr.id) begin
                `uvm_error("SCB_RID", $sformatf("M%0d RID mismatch: exp=%h act=%h", tr.master_id, tr.id, tr.rid))
                ok = 1'b0;
            end

            beat_addr = tr.addr;
            for (int i = 0; i <= tr.len; i++) begin
                bit exp_last = (i == tr.len);
                if (tr.rlast[i] !== exp_last) begin
                    `uvm_error("SCB_RLAST", $sformatf("M%0d RD beat %0d RLAST mismatch: exp=%b act=%b",
                               tr.master_id, i, exp_last, tr.rlast[i]))
                    ok = 1'b0;
                end

                if (bad_axi_fmt) begin
                    beat_resp   = 2'b10;
                    check_rdata = 1'b0;
                end else begin
                    eval_beat(1'b0, beat_addr, 32'b0, 4'hF, beat_resp, check_rdata, exp_rdata);
                end
                beat_addr = next_burst_addr(beat_addr, tr.burst, tr.len);

                if (tr.rresp[i] !== beat_resp) begin
                    `uvm_error("SCB_RRESP", $sformatf("M%0d RD addr=%h beat=%0d RRESP mismatch: exp=%b act=%b",
                               tr.master_id, beat_addr, i, beat_resp, tr.rresp[i]))
                    ok = 1'b0;
                end

                if (check_rdata && (beat_resp == 2'b00) && (tr.rdata[i] !== exp_rdata)) begin
                    `uvm_error("SCB_RDATA", $sformatf("M%0d RD addr=%h beat=%0d RDATA mismatch: exp=%h act=%h",
                               tr.master_id, beat_addr, i, exp_rdata, tr.rdata[i]))
                    ok = 1'b0;
                end
            end
        end

        if (ok) passed_txns++;
        else    failed_txns++;
    endfunction

    function void report_phase(uvm_phase phase);
        super.report_phase(phase);
        `uvm_info("SCB_REPORT", "=================================================", UVM_LOW)
        `uvm_info("SCB_REPORT", $sformatf("TOTAL TRANSACTIONS : %0d (WR=%0d, RD=%0d)", total_txns, write_txns, read_txns), UVM_LOW)
        `uvm_info("SCB_REPORT", $sformatf("TOTAL AXI4 BEATS   : %0d", total_beats), UVM_LOW)
        `uvm_info("SCB_REPORT", $sformatf("PASSED             : %0d", passed_txns), UVM_LOW)
        `uvm_info("SCB_REPORT", $sformatf("FAILED             : %0d", failed_txns), UVM_LOW)
        `uvm_info("SCB_REPORT", "=================================================", UVM_LOW)
    endfunction

endclass

`endif
