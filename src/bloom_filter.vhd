library IEEE;
use IEEE.STD_LOGIC_1164.all;
use IEEE.NUMERIC_STD.all;

entity bloom_filter is
  port (
    clk     : in std_logic;
    rst     : in std_logic;
    key     : in unsigned(31 downto 0);
    add_en  : in std_logic; -- pulse '1' for one cycle to add key
    check   : in std_logic; -- pulse '1' for one cycle to check key
    present : out std_logic; -- '1' = key probably in set (combinational)
    ready   : out std_logic; -- '1' one cycle after check pulse
    busy    : out std_logic -- '1' while add is in progress
  );
end bloom_filter;

architecture behavioral of bloom_filter is

  component hash_fn is
    generic (
      SEED      : unsigned(31 downto 0);
      ADDR_BITS : integer
    );
    port (
      key  : in unsigned(31 downto 0);
      addr : out unsigned(9 downto 0)
    );
  end component;

  component bit_array is
    generic (
      ADDR_BITS : integer
    );
    port (
      clk      : in std_logic;
      wr_en    : in std_logic;
      wr_addr  : in unsigned(9 downto 0);
      rd_addr1 : in unsigned(9 downto 0);
      rd_addr2 : in unsigned(9 downto 0);
      rd_addr3 : in unsigned(9 downto 0);
      rd_bit1  : out std_logic;
      rd_bit2  : out std_logic;
      rd_bit3  : out std_logic
    );
  end component;

  signal addr1, addr2, addr3 : unsigned(9 downto 0);
  signal bit1, bit2, bit3    : std_logic;
  signal wr_en               : std_logic            := '0';
  signal wr_addr             : unsigned(9 downto 0) := (others => '0');

  signal check_reg : std_logic := '0';

  type state_t is (IDLE, WRITE1, WRITE2, WRITE3);
  signal state : state_t := IDLE;

begin

  h1 : hash_fn
  generic map(SEED => x"DEADBEEF", ADDR_BITS => 10)
  port map
    (key => key, addr => addr1);

  h2 : hash_fn
  generic map(SEED => x"CAFEBABE", ADDR_BITS => 10)
  port map
    (key => key, addr => addr2);

  h3 : hash_fn
  generic map(SEED => x"13371337", ADDR_BITS => 10)
  port map
    (key => key, addr => addr3);

  ba : bit_array
  generic map(ADDR_BITS => 10)
  port map
  (
    clk      => clk,
    wr_en    => wr_en,
    wr_addr  => wr_addr,
    rd_addr1 => addr1,
    rd_addr2 => addr2,
    rd_addr3 => addr3,
    rd_bit1  => bit1,
    rd_bit2  => bit2,
    rd_bit3  => bit3
  );

  process (clk)
  begin
    if rising_edge(clk) then
      if rst = '1' then
        state   <= IDLE;
        wr_en   <= '0';
        wr_addr <= (others => '0');
      else
        case state is

          when IDLE =>
            wr_en <= '0';
            if add_en = '1' then
              state <= WRITE1;
            end if;

          when WRITE1 =>
            wr_en   <= '1';
            wr_addr <= addr1;
            state   <= WRITE2;

          when WRITE2 =>
            wr_en   <= '1';
            wr_addr <= addr2;
            state   <= WRITE3;

          when WRITE3 =>
            wr_en   <= '1';
            wr_addr <= addr3;
            state   <= IDLE;

        end case;
      end if;
    end if;
  end process;

  present <= bit1 and bit2 and bit3;
  process (clk)
  begin
    if rising_edge(clk) then
      check_reg <= check;
    end if;
  end process;

  ready <= check_reg;

  busy <= '0' when state = IDLE else
    '1';

end behavioral;
