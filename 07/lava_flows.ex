defmodule LavaFlows do
  @moduledoc """
    Part 1: Find the SHOVEL coordinates by following the instructions
    Part 2: TODO
  """
  
  @input_filepath "input.txt"
  @test_input_filepath "test_input.txt"
  @part_one_target_name "SHOVEL"
  @part_two_target_name "X"
  @instruction_patterns [
    {
      "coord",
      ~r"^(?<node>[A-Z]+) is at (?<x>[0-9]+),(?<y>[0-9]+)$"
    },
    {
      "move",
      ~r"^(?<dst>[A-Z]+) is (?<dx>[-\+]{1}[0-9]+),(?<dy>[-\+]{1}[0-9]+) from (?<src>[A-Z]+)$"
    },
    {
      "mid",
      ~r"^(?<mid>[A-Z]+) is between (?<head>[A-Z]+) and (?<tail>[A-Z]+)$"
    },
  ]

  defp update_node_name_maps(names, idx_to_name, name_to_idx, idx) do
    names
    |> Enum.reduce({idx_to_name, name_to_idx, idx}, fn name, {itn, nti, i} ->
      renamed? = Map.get(nti, name)
      case renamed? do
        nil -> {Map.put(itn, i+1, name), Map.put(nti, name, i+1), i+1}
        _ -> {itn, nti, i}
      end
    end)
  end
  
  defp instruction_names_to_integers(instructions) do
    instructions
    |> Enum.map_reduce({%{}, %{}, 0}, fn {t, m}, {idx_to_name, name_to_idx, idx} ->
        names = case t do
          "coord" -> [Map.get(m, "node")]
          "move" -> [Map.get(m, "dst"), Map.get(m, "src")]
          "mid" -> [Map.get(m, "mid"), Map.get(m, "head"), Map.get(m, "tail")]
        end
        {idx_to_name, name_to_idx, idx} = update_node_name_maps(
          names, idx_to_name, name_to_idx, idx
        )
        integer_instruction = case t do
          "coord" -> Map.put(m, "node", Map.get(name_to_idx, hd(names)))
          "move" -> m
          |> Map.put("dst", Map.get(name_to_idx, hd(names)))
          |> Map.put("src", Map.get(name_to_idx, hd(tl(names))))
          "mid" -> m
          |> Map.put("mid", Map.get(name_to_idx, hd(names)))
          |> Map.put("head",Map.get(name_to_idx, hd(tl(names))))
          |> Map.put("tail",Map.get(name_to_idx, hd(tl(tl(names)))))
        end
        {
          {t, integer_instruction},
          {idx_to_name, name_to_idx, idx}
        }
    end)
  end
  
  defp to_instructions(path) do
    path
    |> File.stream!([:trim_bom, encoding: :utf8])
    |> Stream.map(&String.trim/1)
    |> Stream.map(fn s ->
        @instruction_patterns
        |> Enum.find(fn {_, regex} -> String.match?(s, regex) end)
        |> (fn {type, regex} -> {type, Regex.named_captures(regex, s)} end).()
    end)
    |> instruction_names_to_integers()
  end
  
  defp extract_coord_table(instructions) do
    instructions
    |> Stream.filter(fn {type, _} -> type == "coord" end)
    |> Enum.map(fn {_, %{"node" => node, "x" => x, "y" => y}} ->
        {node, {String.to_integer(x), String.to_integer(y)}}
    end)
    |> Map.new()
  end
  
  defp extract_edge_operations(instructions) do
    instructions
    |> Stream.filter(fn {type, _} -> type != "coord" end)
    |> Enum.reduce(%{}, fn {type, m}, acc ->
        case type do
          "move" ->
            %{"dst" => dst, "dx" => dx, "dy" => dy, "src" => _} = m
            Map.put(acc, dst, &({
              elem(&1, 0) + String.to_integer(dx),
              elem(&1, 1) + String.to_integer(dy)
            }))
          "mid" ->
            %{"mid" => mid, "head" => _, "tail" => _} = m
            Map.put(acc, mid, &({
              Integer.floor_div(elem(&1, 0) + elem(&2, 0), 2),
              Integer.floor_div(elem(&1, 1) + elem(&2, 1), 2)
            }))
        end
    end)
  end
  
  defp extract_graph_structure(instructions) do
    instructions
    |> Enum.reduce(%{}, fn {type, m}, acc ->
        from = case type do
          "coord" -> Map.get(m, "node")
          "move" -> Map.get(m, "dst")
          "mid" -> Map.get(m, "mid")
        end
        to = case type do
          "coord" -> []
          "move" -> [Map.get(m, "src")]
          "mid" -> [Map.get(m, "head"), Map.get(m, "tail")]
        end
        Map.put(acc, from, to)
    end)
  end
  
  defp do_instructions(graph, coords, edge_ops, target) do
    neighbours = graph
    |> Map.get(target, [])
    op = Map.get(edge_ops, target)
    case length(neighbours) do
      0 -> Map.get(coords, target)
      1 -> 
        neighbour = hd(neighbours)
        op.(do_instructions(graph, coords, edge_ops, neighbour))
      2 -> 
        neighbour_a = hd(neighbours)
        neighbour_b = hd(tl(neighbours))
        op.(do_instructions(graph, coords, edge_ops, neighbour_a),
        do_instructions(graph, coords, edge_ops, neighbour_b))
    end
  end

  # O(V + E)
  defp locate_target_from_graph(target_name) do
    # i) Build directed graph from instruction lines
    # ii) Nodes without outgoing edges are saved in a coordinate table 
    # iii) Traverse the graph from the target to the connected leaves
    # As we start directly from SHOVEL, no need for topological sort.
    # For each node on the path: operate on its neighbours and/or return coords
    {instructions, {_, name_to_idx, _}} = to_instructions(@input_filepath)

    target_idx = Map.get(name_to_idx, target_name)

    coord_table = extract_coord_table(instructions)

    edge_operations = extract_edge_operations(instructions)

    graph = extract_graph_structure(instructions)

    do_instructions(graph, coord_table, edge_operations, target_idx)
  end

  def part_one() do
    @part_one_target_name
    |> locate_target_from_graph()
  end

  def part_two() do
  end
end
