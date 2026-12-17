defmodule FoggyForest do
  @moduledoc """
  Count the number of squares with '#' as corners
  """

  defp read_table_file() do
    table = File.stream!("input.txt", [:trim_bom, encoding: :utf8])
    |> Stream.map(&String.trim/1)
    |> Stream.map(&String.to_charlist/1)
    |> Enum.to_list()
    |> Enum.map(&List.to_tuple/1)
    {length(table), List.to_tuple(table)} # To use O(1) tuple member access
  end

  defp table_to_indeces_enum(n) do
    # Stream here as there is no need for the intermediate list to be allocated
    Stream.map(0..n*n-1, fn i -> {Integer.floor_div(i, n), Integer.mod(i, n)} end)
  end

  defp check_squares(_, _, 1) do
    0
  end

  defp check_squares(table, {row, col}, size) do
    top_left = Kernel.elem(Kernel.elem(table, row), col)
    top_right = Kernel.elem(Kernel.elem(table, row), col + size - 1)
    bottom_left = Kernel.elem(Kernel.elem(table, row + size - 1), col)
    bottom_right = Kernel.elem(Kernel.elem(table, row + size - 1), col + size - 1)

    if top_left == ?# && top_right == ?# && bottom_left == ?# && bottom_right == ?# do
      1 + check_squares(table, {row, col}, size - 1)
    else
      check_squares(table, {row, col}, size - 1)
    end
  end

  defp do_count_squares({n, table}) do
    table_to_indeces_enum(n)
    |> Enum.reduce(0, fn {i, j}, acc -> acc + check_squares(table, {i, j}, n - max(i, j)) end)
  end

  # If table is NxN: O(N^3) due to O(N) square sizes per position with O(1) tuple member access
  @spec count_squares() :: integer()
  def count_squares() do
    read_table_file()
    |> do_count_squares()
  end
  
  defp check_pivot(_, {row, col}, {down, right}, table_length) when (col + right > table_length - 1 or row + down > table_length - 1) do
    0
  end

  defp check_pivot(_, {row, col}, {down, right}, _) when (col - down < 0 or row + right < 0) do
    0
  end

  defp check_pivot(table, {row, col}, {down, right}, _) do
    a = Kernel.elem(Kernel.elem(table, row), col)
    b = Kernel.elem(Kernel.elem(table, row + down), col + right)
    c = Kernel.elem(Kernel.elem(table, row + down + right), col + right - down)
    d = Kernel.elem(Kernel.elem(table, row + right), col - down)
    if a == ?# && b == ?# && c == ?# && d == ?# do
      1
    else
      0
    end
  end

  defp check_rotations(_, {_, col}, _, table_length) when(col == 0 or col == table_length - 1) do
    0
  end

  defp check_rotations(_, {row, _}, _, table_length) when(row == table_length - 2 or row == table_length - 1) do
    0
  end

  defp check_rotations(_, {row, _}, size, table_length) when (row + size > table_length - 1) do
    0
  end

  defp check_rotations(table, {row, col}, size, table_length) do  
    # Again, Enum.reduce() can be used directly instead of allocating the {i, j} map per call
    current = Enum.reduce(1..size-1, 0, fn i, acc -> 
      acc + check_pivot(table, {row, col}, {i, size - i}, table_length) 
    end)
    current + check_rotations(table, {row, col}, size + 1, table_length)
  end

  defp do_count_rotations({n, table}) do
    table_to_indeces_enum(n)
    |> Enum.reduce(0, fn {i, j}, acc -> acc + check_rotations(table, {i, j}, 2, n) end)
  end

  @spec count_squares_with_rotations() :: integer()
  def count_squares_with_rotations() do
    read_table_file()
    |> (fn {n, table} -> do_count_squares({n, table}) + do_count_rotations({n, table}) end).()
  end
end

