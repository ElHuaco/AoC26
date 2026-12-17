defmodule FulminatingFarmland do
  @moduledoc """
  Starting from a Red waypoing, compute the distance that the robot will travel
  given the input instruction
  """
  @waypoints [?r, ?o, ?y, ?g, ?b, ?v]
  @num_waypoints Kernel.length(@waypoints)
  @distances Map.new(
    1..@num_waypoints,
    fn i -> {Enum.at(@waypoints, i - 1),
      Map.new(
        1..@num_waypoints,
        fn j -> {Enum.at(@waypoints, j - 1),
          if j > i do
            j - i
          else
            @num_waypoints - i + j
          end
        }
        end 
      )
    }
    end
  )

  @spec compute_distance() :: integer()
  def compute_distance() do
    File.read!("input.txt", [:trim_bom, encoding: :utf8])  # Instead of stream!() |> at(0) for a single line
    |> String.trim()
    |> String.to_charlist()
    |> Enum.reduce({?r, 0}, fn to, {from, acc} -> {to, acc + @distances[from][to]} end) # Accumulator can keep track of src waypoint
    |> Kernel.elem(1)
  end

  @spec compute_distance(charlist()) :: integer()
  def compute_distance(instruction) do
    instruction
    |> Enum.reduce({?r, 0}, fn to, {from, acc} -> {to, acc + @distances[from][to]} end)
    |> Kernel.elem(1)
  end

   
  defp do_rearrange(_, [], result) do
    Enum.reverse(result)
  end

  defp do_rearrange(c, inst, result) do
    from_idx = Enum.find_index(@waypoints, &(&1 == c)) + 1
    check_order = Enum.concat(Range.new(from_idx, 1, -1), Range.new(@num_waypoints, from_idx + 1, -1))
    to_idx = Enum.find_value(check_order, fn x -> Enum.find_index(inst, fn y -> y == Enum.at(@waypoints, x - 1) end) end)
    d = Enum.at(inst, to_idx)
    {_, inst} = List.pop_at(inst, to_idx)
    do_rearrange(d, inst, [d|result])
  end

  defp rearrange_instruction_for_max_dist(instruction) do
    do_rearrange(?r, instruction, ~c"")
  end

  @spec compute_max_distance() :: integer()
  def compute_max_distance() do
    File.read!("input.txt", [:trim_bom, encoding: :utf8])  # Instead of stream!() |> at(0) for a single line
    |> String.trim()
    |> String.to_charlist()
    |> rearrange_instruction_for_max_dist()
    |> compute_distance()
  end
end

