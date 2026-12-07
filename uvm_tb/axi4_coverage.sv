`ifndef AXI4_COVERAGE_SV
`define AXI4_COVERAGE_SV

import uvm_pkg::*;
`include "uvm_macros.svh"

class axi4_coverage extends uvm_subscriber #(axi4_seq_item);
    `uvm_component_utils(axi4_coverage)

    int unsigned m_hits[3];
    int unsigned slave_hits[7]; // 0..5 = UART..PWM, 6 = UNMAPPED
    int unsigned dir_hits[2];
    int unsigned burst_hits[3]; // 0=FIXED, 1=INCR, 2=WRAP/RES
    int unsigned len_hits[2];   // 0=single, 1=multi-beat
    int unsigned resp_hits[2];  // 0=OKAY, 1=SLVERR
    int unsigned m_s_d_hits[3][7][2];

    function new(string name = "axi4_coverage", uvm_component parent = null);
        super.new(name, parent);
    endfunction

    function void write(axi4_seq_item t);
        int s_idx, b_idx, l_idx, r_idx;
        logic [1:0] resp;

        s_idx = (t.addr[31:20] == 12'h000 && t.addr[19:16] <= 4'h5) ? t.addr[19:16] : 6;
        b_idx = (t.burst[1] == 1'b1) ? 2 : t.burst[0];
        l_idx = (t.len == 0) ? 0 : 1;
        resp  = t.is_write ? t.bresp : t.rresp[t.len];
        r_idx = (resp == 2'b00) ? 0 : 1;

        m_hits[t.master_id]++;
        slave_hits[s_idx]++;
        dir_hits[t.is_write]++;
        burst_hits[b_idx]++;
        len_hits[l_idx]++;
        resp_hits[r_idx]++;
        m_s_d_hits[t.master_id][s_idx][t.is_write]++;
    endfunction

    function void report_phase(uvm_phase phase);
        int m_cov = 0, s_cov = 0, msd_cov = 0;
        real total_pct;
        super.report_phase(phase);

        for (int m = 0; m < 3; m++) if (m_hits[m] > 0) m_cov++;
        for (int s = 0; s < 7; s++) if (slave_hits[s] > 0) s_cov++;
        for (int m = 0; m < 3; m++)
            for (int s = 0; s < 7; s++)
                for (int d = 0; d < 2; d++)
                    if (m_s_d_hits[m][s][d] > 0) msd_cov++;

        total_pct = (100.0 * msd_cov) / 42.0;
        `uvm_info("COV_REPORT", "=================================================", UVM_LOW)
        `uvm_info("COV_REPORT", $sformatf("Masters covered        : %0d / 3", m_cov), UVM_LOW)
        `uvm_info("COV_REPORT", $sformatf("Slaves+Unmapped covered: %0d / 7", s_cov), UVM_LOW)
        `uvm_info("COV_REPORT", $sformatf("Burst types (FIX/INC/W): %0d/%0d/%0d", burst_hits[0], burst_hits[1], burst_hits[2]), UVM_LOW)
        `uvm_info("COV_REPORT", $sformatf("Single vs Multi-beat   : %0d / %0d", len_hits[0], len_hits[1]), UVM_LOW)
        `uvm_info("COV_REPORT", $sformatf("Responses (OKAY/SLVERR): %0d / %0d", resp_hits[0], resp_hits[1]), UVM_LOW)
        `uvm_info("COV_REPORT", $sformatf("Master x Slave x Dir   : %0d / 42 (%.2f%%)", msd_cov, total_pct), UVM_LOW)
        `uvm_info("COV_REPORT", "=================================================", UVM_LOW)
    endfunction

endclass

`endif
