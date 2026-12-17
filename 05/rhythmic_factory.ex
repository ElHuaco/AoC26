defmodule RhythmicFactory do
  @moduledoc """
  Part 1: Sum every reachable number with at most three button presses.
  Part 2: Sum every reachable number with any combination of button presses
  that result in a number with less than or equal to 4 digits.
  """
  @max_button_presses 3

  defp append(button, number) do
    number * 10 + String.to_integer(button)
  end
  defp mul(button, number) do
    button
    |> String.trim("*")
    |> String.to_integer
    |> Kernel.*(number)
  end
  defp division(button, number) do
    button
    |> String.trim_leading("/")
    |> String.to_integer
    |> (fn n -> Integer.floor_div(number, n) end).()
  end
  defp rep(button, number) do
    number
    |> Integer.to_string()
    |> String.replace(String.at(button, 0), String.at(button, 3))
    |> String.to_integer()
  end
  defp oct(_, number) do
    number
    |> Integer.to_string(8)
    |> String.to_integer()
  end
  defp bksp(_, number) do
    number = number
    |> Integer.to_charlist()
    |> Enum.reverse()
    |> (fn [_h | t] -> t end).()
    |> Enum.reverse()
    if [] == number do
      0
    else
      number
      |> List.to_string()
      |> String.to_integer()
    end
  end
  
  defp actions(), do: [
    {~r"^[0-9]$", &append/2},
    {~r"^\*[0-9]$", &mul/2},
    {~r"^\/[0-9]$", &division/2},
    {~r"^[0-9]->[0-9]$", &rep/2},
    {~r"^oct$", &oct/2},
    {~r"^bksp$", &bksp/2}
  ]

  defp take_action(button, number) do
    case Enum.find(actions(), fn {regex, _} ->
        String.match?(button, regex) end) do
      {_, foo} -> foo.(button, number)
      nil -> raise "Unknown button #{}"
    end
  end

  defp press_button(_, button, []) do
    take_action(button, 0)
  end
  defp press_button(reached, button, lst) do
    take_action(button, Map.get(reached, Enum.join(lst, " ")))
  end

  defp combinations(_, size, max_size) when size == max_size, do: [[]]
  defp combinations(lst, size, max_size) do
    Enum.flat_map(lst, fn a ->
      Enum.map(combinations(lst, size + 1, max_size), fn b ->
        [a | b]
      end)
    end)
  end
  defp combinations(lst, max_size), do: combinations(lst, 0, max_size)

  defp parse_buttons() do
    "input.txt"
    |> File.read!([:trim_bom, encoding: :utf8])
    |> String.split()
    |> Enum.map(fn s -> String.trim(String.trim(s, "["), "]") end)
  end

  def part_one() do
    buttons = parse_buttons()
    1..@max_button_presses # Bottom-up
    |> Enum.map(fn l -> combinations(buttons, l) end)
    |> Enum.reduce(%{}, fn combs_of_given_size, reached ->
        new_reached = Enum.reduce(combs_of_given_size, reached, fn c, acc ->
          n = press_button(acc, hd(c), tl(c))
          Map.put_new(acc, Enum.join(c, " "), n)
      end)
        Map.merge(reached, new_reached)
    end)
    |> Map.values()
    |> Enum.uniq()
    |> Enum.sum()
  end

  defp traverse_combinations(%{}, [], buttons) do
    reached = Enum.reduce(buttons, %{}, fn b, reached ->
      n = press_button(reached, b, [])
      if length(Integer.digits(n)) > 4 do
        Map.put_new(reached, b, nil)
      else
        Map.put_new(reached, b, n)
      end
    end)
    Enum.reduce(buttons, reached, fn b, new_reached ->
      Map.merge(new_reached, traverse_combinations(new_reached, [b], buttons))
    end)
  end
  defp traverse_combinations(reached, current, buttons) do
    key = Enum.join(current, " ")
    if Map.get(reached, key) == nil do
      reached
    else
      new_reached = Enum.reduce(buttons, reached, fn b, new_reached ->
        n = press_button(new_reached, b, current)
        if (n == nil) ||
           (n in Enum.filter(Map.values(reached), fn el -> el != nil end)) ||
           length(Integer.digits(n)) > 4 do
          Map.put_new(new_reached, "#{b} " <> key, nil)
        else
          Map.put_new(new_reached, "#{b} " <> key, n)
        end
      end)
      Enum.reduce(buttons, new_reached, fn b, next ->
        Map.merge(next, traverse_combinations(next, [b | current], buttons))
      end)
    end
  end
                                                                              
  def part_two() do
    traverse_combinations(%{}, [], parse_buttons())
    |> Map.values()
    |> Enum.uniq()
    |> Enum.filter(fn el -> el != nil end)
    |> Enum.sum()
  end
end
