library IEEE;
use IEEE.STD_LOGIC_1164.all;
use IEEE.NUMERIC_STD.all;
use STD.ENV.all;

entity tb_bloom_filter is
end tb_bloom_filter;

architecture behavioral of tb_bloom_filter is

  component bloom_filter is
    port (
      clk     : in std_logic;
      rst     : in std_logic;
      key     : in unsigned(31 downto 0);
      add_en  : in std_logic;
      check   : in std_logic;
      present : out std_logic;
      ready   : out std_logic;
      busy    : out std_logic
    );
  end component;

  signal clk     : std_logic             := '0';
  signal rst     : std_logic             := '0';
  signal key     : unsigned(31 downto 0) := (others => '0');
  signal add_en  : std_logic             := '0';
  signal check   : std_logic             := '0';
  signal present : std_logic;
  signal ready   : std_logic;
  signal busy    : std_logic;

  -- 100 MHz clock: 10 ns period
  constant CLK_PERIOD : time := 10 ns;

  procedure add_key(
    constant k     : in unsigned(31 downto 0);
    signal key_sig : out unsigned(31 downto 0);
    signal add_sig : out std_logic
  ) is
  begin
    key_sig <= k;
    add_sig <= '1';
    wait until rising_edge(clk);
    add_sig <= '0';
    -- Wait 3 more cycles for WRITE1→WRITE2→WRITE3→IDLE
    wait until rising_edge(clk);
    wait until rising_edge(clk);
    wait until rising_edge(clk);
    wait until rising_edge(clk); -- extra margin
  end procedure;

  procedure check_key(
    constant k       : in unsigned(31 downto 0);
    signal key_sig   : out unsigned(31 downto 0);
    signal check_sig : out std_logic
  ) is
  begin
    key_sig   <= k;
    check_sig <= '1';
    wait until rising_edge(clk);
    check_sig <= '0';
    wait until rising_edge(clk); -- wait for ready pulse
  end procedure;

begin

  uut : bloom_filter
  port map
  (
    clk     => clk,
    rst     => rst,
    key     => key,
    add_en  => add_en,
    check   => check,
    present => present,
    ready   => ready,
    busy    => busy
  );

  clk <= not clk after CLK_PERIOD / 2;

  process
    variable fp_count : integer := 0;
  begin

    rst <= '1';
    wait until rising_edge(clk);
    rst <= '0';
    wait until rising_edge(clk);

    report "=== TEST 1: Basic add + check ===";
    add_key(x"DEAD0001", key, add_en);
    check_key(x"DEAD0001", key, check);
    assert present = '1'
    report "FAIL: 0xDEAD0001 should be present after add"
      severity error;
    report "PASS: 0xDEAD0001 found after add";

    report "=== TEST 2: Multiple keys ===";
    add_key(x"DEAD0002", key, add_en);
    add_key(x"DEAD0003", key, add_en);
    add_key(x"DEAD0004", key, add_en);

    check_key(x"DEAD0002", key, check);
    assert present = '1'
    report "FAIL: 0xDEAD0002 should be present"
      severity error;

    check_key(x"DEAD0003", key, check);
    assert present = '1'
    report "FAIL: 0xDEAD0003 should be present"
      severity error;

    check_key(x"DEAD0004", key, check);
    assert present = '1'
    report "FAIL: 0xDEAD0004 should be present"
      severity error;
    report "PASS: All three keys found";

    report "=== TEST 3: Unknown key (should be absent) ===";
    check_key(x"CAFE1234", key, check);
    if present = '1' then
      report "NOTE: 0xCAFE1234 is a false positive (acceptable)";
    else
      report "PASS: 0xCAFE1234 correctly not found";
    end if;

    report "=== TEST 4: Busy flag ===";
    key    <= x"AAAAAAAA";
    add_en <= '1';
    wait until rising_edge(clk);
    add_en <= '0';
    wait for 1 ns;
    assert busy = '1'
    report "FAIL: busy should be 1 after add_en pulse"
      severity error;
    wait until rising_edge(clk);
    wait until rising_edge(clk);
    wait until rising_edge(clk);
    wait until rising_edge(clk);
    wait for 1 ns;
    assert busy = '0'
    report "FAIL: busy should be 0 after 4 cycles"
      severity error;
    report "PASS: busy flag behaves correctly";

    report "=== TEST 5: Ready pulses 1 cycle after check ===";
    key   <= x"DEAD0001";
    check <= '1';
    wait until rising_edge(clk);
    check <= '0';
    assert ready = '0'
    report "FAIL: ready should be 0 on the same cycle as check"
      severity error;
    wait until rising_edge(clk);
    assert ready = '1'
    report "FAIL: ready should be 1 one cycle after check"
      severity error;
    wait until rising_edge(clk);
    assert ready = '0'
    report "FAIL: ready should go back to 0"
      severity error;
    report "PASS: ready timing is correct";

    report "=== TEST 6: False positive rate (100 keys, 1000 unknowns) ===";
    -- Add 100 sequential keys
    for i in 1 to 100 loop
      add_key(to_unsigned(i, 32), key, add_en);
    end loop;

    -- Check 1000 keys that were NOT added (starting from 10001)
    fp_count := 0;
    for i in 10001 to 11000 loop
      check_key(to_unsigned(i, 32), key, check);
      if present = '1' then
        fp_count := fp_count + 1;
      end if;
    end loop;

    report "False positives: " & integer'image(fp_count) & " / 1000";
    report "False positive rate: " & integer'image(fp_count / 10) & "." &
      integer'image(fp_count mod 10) & "%";

    -- Expected ~1.7% = ~17 false positives. Warn if way off.
    assert fp_count < 100
    report "FAIL: false positive rate suspiciously high (>10%)"
      severity error;

    report "=== All tests complete ===";
    stop;
  end process;

end behavioral;
