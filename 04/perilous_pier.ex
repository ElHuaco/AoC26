defmodule PerilousPier do
  @moduledoc """
    Compute smallest number of instructions that print each barcode.
    An instruction set prints itself on loop until the input barcode is matched.
  """
  defp read_file(path) do
    path
    |> File.stream!([:trim_bom, encoding: :utf8])
    |> Stream.map(&String.trim/1)
    |> Stream.map(&String.to_charlist/1)
  end

  defp combination([], _), do: [[]]
  defp combination(_, 0), do: [[]]
  defp combination(lst, num) do
    Enum.flat_map(lst, fn x ->
      Enum.map(combination(lst, num - 1), fn y ->
        [x|y]
      end)
    end)
  end

  defp find_all_candidates(barcode) do
    present_colors = barcode
    |> Stream.filter(fn el -> el != ?? end)
    |> Enum.uniq()
    n_blanks = Enum.count(barcode, fn el -> el == ?? end)
    cond do
      n_blanks == 0 -> [barcode]
      length(present_colors) == 0 -> [~c"r"]
      true ->
        blank_positions = Enum.filter(0..length(barcode)-1, fn el -> 
          Enum.at(barcode, el) == ??
        end)
        combinations = combination(present_colors, n_blanks)
        combination_map = Enum.zip(blank_positions, 0..(n_blanks-1))
        |> Map.new()
        Enum.map(combinations, fn comb ->
          Enum.map(0..(length(barcode)-1), fn idx ->
            case Enum.find(blank_positions, fn el -> el == idx end) do
              nil -> Enum.at(barcode, idx)
              _ -> Enum.at(comb, combination_map[idx])
            end
          end)
        end)
    end
  end

  defp compute_cycle_size(code) do
    if length(code) > 1 do
      cycles = 1..(length(code)-1)
      |> Enum.map(fn size -> {size, Enum.slice(code, 0, size)} end)
      |> Enum.map(fn {size, pattern} -> {size,
          List.duplicate(pattern, Integer.ceil_div(length(code), size))}
        end)
      |> Enum.map(fn {size, pattern} -> {size,
          String.contains?("#{pattern}", "#{code}")
        } end)
      |> Enum.filter(fn {_, is_cycle?} -> is_cycle? end)
      if length(cycles) == 0 do
        length(code)
      else
        cycles
        |> Enum.sort(fn {size1, _}, {size2, _} -> size1 <= size2 end)
        |> Enum.at(0)
        |> elem(0)
      end
    else
      1
    end
  end

  defp shortest_generating_sequence(barcode) do
    barcode
    |> find_all_candidates()
    |> Stream.map(&compute_cycle_size/1)
    |> Enum.sort(:asc)
    |> Enum.at(0)
  end

  def required_instructions_brute_force() do
    read_file("input.txt")
    |> Stream.map(&shortest_generating_sequence/1)
    |> Enum.sum()
  end
  
  defp plausible_length?(len, barcode) do
    plausible? = barcode
    |> Enum.chunk_every(len)
    |> Enum.zip_reduce(true, fn els, plausible? ->
        plausible? && length(Enum.uniq(els)) <= 2
      end)
    if plausible? do
      {:halt, len}
    else
      {:cont, len}
    end
  end

  defp find_smallest_plausible_length(barcode) do
    1..length(barcode)
    |> Enum.reduce_while(0, fn l, _ ->
      plausible_length?(l, barcode)
      end)
  end

  def required_single_instruction_optimized() do
    File.read!("input4.txt")
    |> String.trim()
    |> String.to_charlist()
    |> find_smallest_plausible_length()
  end

end
