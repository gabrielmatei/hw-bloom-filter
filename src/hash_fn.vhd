library IEEE;
use IEEE.STD_LOGIC_1164.all;
use IEEE.NUMERIC_STD.all;

entity hash_fn is
  generic (
    SEED      : unsigned(31 downto 0) := x"00000000";
    ADDR_BITS : integer               := 10
  );
  port (
    key  : in unsigned(31 downto 0);
    addr : out unsigned(ADDR_BITS - 1 downto 0)
  );
end hash_fn;

architecture behavioral of hash_fn is
  signal mixed : unsigned(31 downto 0);
begin
  -- Multiplicative hash using a golden ratio prime to strongly mix bits.
  mixed <= resize((key xor SEED) * x"9E3779B9", 32);

  -- Take the highest bits for the best dispersion
  addr <= mixed(31 downto 32 - ADDR_BITS);

end behavioral;
