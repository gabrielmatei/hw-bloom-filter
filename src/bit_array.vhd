library IEEE;
use IEEE.STD_LOGIC_1164.all;
use IEEE.NUMERIC_STD.all;

entity bit_array is
  generic (
    ADDR_BITS : integer := 10 -- 2^10 = 1024 bits
  );
  port (
    clk : in std_logic;

    wr_en   : in std_logic;
    wr_addr : in unsigned(ADDR_BITS - 1 downto 0);

    rd_addr1 : in unsigned(ADDR_BITS - 1 downto 0);
    rd_addr2 : in unsigned(ADDR_BITS - 1 downto 0);
    rd_addr3 : in unsigned(ADDR_BITS - 1 downto 0);
    rd_bit1  : out std_logic;
    rd_bit2  : out std_logic;
    rd_bit3  : out std_logic
  );
end bit_array;

architecture behavioral of bit_array is

  type bit_store_t is array(0 to 2 ** ADDR_BITS - 1) of std_logic;
  signal store : bit_store_t := (others => '0');

begin

  process (clk)
  begin
    if rising_edge(clk) then
      if wr_en = '1' then
        store(to_integer(wr_addr)) <= '1';
      end if;
    end if;
  end process;

  rd_bit1 <= store(to_integer(rd_addr1));
  rd_bit2 <= store(to_integer(rd_addr2));
  rd_bit3 <= store(to_integer(rd_addr3));

end behavioral;
