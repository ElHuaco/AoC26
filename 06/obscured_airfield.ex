defmodule ObscuredAirfield do
  @moduledoc """
  Part 1: Find the node that is in the middle of the grid
  Part 2: Find the coordinates of node 2026 given three other node coordinates
  """

  @input_filepath "input.txt"
  @part_two_vertex_coords %{
   1 => {47, 30},
   2 => {29, 59},
   3 => {56, 35}
  }
  @part_two_vertex_target 2026
  
  defp fill_undirected_adjacencies(adj_map, num_vertices) do
    1..num_vertices
    |> Enum.reduce(adj_map, fn v, acc ->
      acc
      |> Map.get(v)
      |> Enum.reduce(acc, fn u, acc2 ->
        case MapSet.member?(Map.get(acc2, u), v) do
          true -> acc2
          false -> Map.put(acc2, u, MapSet.put(Map.get(acc2, u), v))
        end
      end)
    end)
  end

  defp to_adjacency_list(map, num_vertices) do
    src_vertices = MapSet.new(Map.keys(map))
    1..num_vertices
    |> Enum.reduce(map, fn u, acc ->
      case MapSet.member?(src_vertices, u) do
        true -> acc
        false -> Map.put(acc, u, MapSet.new())
      end
    end)
    |> fill_undirected_adjacencies(num_vertices)
  end

  defp rename_vertex_name_to_vertex_idx(integer_lst) do
    {name_to_idx, idx_to_name, _} = integer_lst
    |> Enum.reduce({%{}, %{}, 1}, fn [src | dsts], {n, m, idx} ->
        is_renamed = Map.get(n, src)
        {n, m} = case is_renamed do
          nil -> {Map.put(n, src, idx), Map.put(m, idx, src)}
          _ -> {n, m}
        end
        idx = case is_renamed do
          nil -> idx + 1
          _ -> idx
        end
        Enum.reduce(dsts, {n, m, idx}, fn v, {n2, m2, idx2} ->
            is_renamed2 = Map.get(n2, v)
            {n2, m2} = case is_renamed2 do
              nil -> {Map.put(n2, v, idx2), Map.put(m2, idx2, v)}
              _ -> {n2, m2}
            end
            idx2 = case is_renamed2 do
              nil -> idx2 + 1
              _ -> idx2
            end
            {n2, m2, idx2}
        end)
    end)
    integer_lst = integer_lst
    |> Enum.map(fn [src | dsts] ->
        [Map.get(name_to_idx, src) | Enum.map(dsts, &name_to_idx[&1])]
    end)
    {integer_lst, idx_to_name}
  end

  defp to_integer_list(path) do
    path
    |> File.stream!([:trim_bom, encoding: :utf8])
    |> Stream.map(&String.trim/1)
    |> Stream.map(fn s ->
        [src | [dsts | []]] = String.split(s, "-")
        src = String.to_integer(src)
        dsts = dsts
        |> String.split(",")
        |> Enum.map(&String.to_integer/1)
        [src | dsts]
    end)
  end

  defp parse_input_to_adjacency_list(filepath) do
    {input, vertex_map_idx_to_name} = filepath
    |> to_integer_list()
    |> rename_vertex_name_to_vertex_idx()

    num_vertices = input
    |> Enum.reduce(0, fn [src | dsts], acc ->
      Enum.max([acc, src, Enum.max(dsts)])
    end)
    if rem(num_vertices, 2) != 1, do: raise "Grid must have a center point"

    graph = input
    |> Enum.map(fn [src | dsts] ->
      {src, MapSet.new(dsts)}
    end)
    |> Map.new()
    |> to_adjacency_list(num_vertices)
    {graph, num_vertices, vertex_map_idx_to_name}
  end

  defp find_grid_middle(graph) do
    # Remove vertices with less than 4 neighbours
    # Repeat until only one vertex has 4 neighbours: the grid middle
    to_remove = graph
    |> Stream.filter(fn {_, ms} -> MapSet.size(ms) < 4 end)
    |> Stream.map(fn {u, _} -> u end)
    |> MapSet.new()
    if MapSet.size(to_remove) == 8 do
      graph
      |> Map.filter(fn {_, ms} -> MapSet.size(ms) == 4 end)
      |> Map.to_list()
      |> hd()
      |> elem(0)
    else
      graph = to_remove
      |> Enum.reduce(graph, fn u, g ->
        g
        |> Map.get(u)
        |> Enum.reduce(g, fn v, g2 ->
          g2
          |> Map.get(v)
          |> MapSet.delete(u)
          |> (fn ms -> Map.put(g2, v, ms) end).()
        end)
        |> Map.delete(u)
      end)
      find_grid_middle(graph)
    end
  end

  # O(E + V^3/2) for adjacency list building and recursive trim
  def part_one() do
    {graph, _, vertex_map_idx_to_name} = @input_filepath
    |> parse_input_to_adjacency_list()

    grid_middle = find_grid_middle(graph)
    Map.get(vertex_map_idx_to_name, grid_middle)
  end

  defp bfs_visit(graph, queue, visited, distances) do
    case :queue.peek(queue) do
      :empty -> distances
      {:value, u} ->
        queue = :queue.drop(queue)
        {queue, visited, distances} = graph
        |> Map.get(u)
        |> Stream.filter(fn v -> Map.get(visited, v) == false end)
        |> Enum.reduce({queue, visited, distances}, fn v, {q_acc, v_acc, d_acc} ->
            v_acc = Map.put(v_acc, v, true)
            d_acc = Map.put(d_acc, v, 1 + Map.get(d_acc, u))
            {:queue.in(v, q_acc), v_acc, d_acc}
        end)
        bfs_visit(graph, queue, visited, distances)
    end
  end

  defp find_distances(graph, num_vertices, from) do
    visited = 1..num_vertices
    |> Stream.map(fn u -> if u != from do false else true end end)
    |> Enum.with_index()
    |> Map.new(fn {v, idx} -> {idx + 1, v} end)
    distances = 1..num_vertices
    |> Stream.map(fn u -> if u != from do nil else 0 end end)
    |> Enum.with_index()
    |> Map.new(fn {d, idx} -> {idx + 1, d} end)
    queue = :queue.in(from, :queue.new())
    graph
    |> bfs_visit(queue, visited, distances)
  end

  defp find_corners(grid_middle, graph, num_vertices) do
    middle_to_corner = round(num_vertices ** 0.5) - 1
    find_distances(graph, num_vertices, grid_middle)
    |> Enum.filter(fn {_, d} -> d == middle_to_corner end)
    |> Enum.map(fn {u, _} -> u end)

  end

  defp square_symmetries() do
    [
      &({elem(&1, 0), elem(&1, 1)}),            # Identity
      &({elem(&1, 0), -1 * elem(&1, 1)}),       # Vertical flip
      &({-1 * elem(&1, 0), elem(&1, 1)}),       # Horizontal flip
      &({-1 * elem(&1, 1), elem(&1, 0)}),       # 90 deg clockwise
      &({elem(&1, 1), -1 * elem(&1, 0)}),       # 90 deg counter-clockwise
      &({elem(&1, 1), elem(&1, 0)}),            # Flip along first diagonal
      &({-1 * elem(&1, 1), -1 * elem(&1, 0)}),  # Flip along second diagonal
      &({-1 * elem(&1, 0), -1 * elem(&1, 1)}),  # 180 deg
    ]
  end

  defp find_matching_grid_configuration(
    [top_left|[top_right| [bottom_left | _]]],
    graph,
    num_vertices,
    fixed_points,
    target
  ) do
    top_left_distances = find_distances(graph, num_vertices, top_left)
    top_right_distances = find_distances(graph, num_vertices, top_right)
    corner_coord_map = fixed_points
    |> Map.keys()
    |> Enum.map(fn u ->
        coord_a = Map.get(top_left_distances, u)
        coord_b = Map.get(top_right_distances, u)
        {{coord_a, coord_b}, u}
    end)
    |> Map.new()
    |> (fn m -> 
        coord_a = Map.get(top_left_distances, target)
        coord_b = Map.get(top_right_distances, target)
        Map.put(m, {coord_a, coord_b}, target)
    end).()
    n = round(num_vertices ** 0.5)
    {node_grid_corner_coord, _} = 1..n
    |> Enum.map_reduce(0, fn _, acc ->
        {
          1..n
          |> Enum.map(fn col ->
              Map.get(corner_coord_map, {acc+col, acc+n-1-col})
          end),
          acc + 1
        }
    end)
    center_coord_map = 0..(n-1)
    |> Enum.reduce(%{}, fn row, acc ->
        0..(n-1)
        |> Enum.reduce(acc, fn col, acc2 ->
            u = Enum.at(Enum.at(node_grid_corner_coord, row), col)
            if u == nil do
              acc2
            else
              t = Integer.floor_div(n - 1, 2)
              Map.put(acc, u, {row - t, col - t})
            end
        end)
    end)
    if length(Map.to_list(center_coord_map)) != length(Map.to_list(@part_two_vertex_coords)) + 1 do
      IO.inspect("Chose same-diagonal corners! Retrying with swapped corners...") 
      find_matching_grid_configuration(
        [top_left | [bottom_left | [top_right | []]]],
        graph,
        num_vertices,
        fixed_points,
        target
      )
    else
      {_, sym_idx, {dx, dy}} = square_symmetries()
      |> Enum.with_index()
      |> Enum.map(fn {sym, idx} ->
          displacements = fixed_points
          |> Map.keys()
          |> Enum.map(fn u ->
              t = Integer.floor_div(n - 1, 2)
              {x, y} = Map.get(center_coord_map, u)
              {x, y} = sym.({x, y})
              {u, {x + t, y + t}}
          end)
          |> Map.new()
          |> Enum.map(fn {u, {x, y}} ->
              {fixed_x, fixed_y} = Map.get(fixed_points, u)
              {fixed_x - x, fixed_y - y}
          end)
          matching_sym? = displacements
          |> Enum.all?(fn {dx, dy} ->
              dx == elem(Enum.at(displacements, 0), 0) &&
              dy == elem(Enum.at(displacements, 0), 1)
          end)
          {matching_sym?, idx, {elem(Enum.at(displacements, 0), 0), elem(Enum.at(displacements, 0), 1)}}
      end)
      |> Enum.find(fn {matching?, _, _} -> matching? end)
      center_coord_map
      |> Map.get(target)
      |> (fn {x, y} ->
        sym = Enum.at(square_symmetries(), sym_idx)
        t = Integer.floor_div(n - 1, 2)
        {x, y} = sym.({x, y})
        {x + dx + t, y + dy + t}
      end).()
    end
  end

  # O(E + V^3/2)
  def part_two() do
    # A square has 8 possible configurations when rotated and flipped.
    # Any two grid points not on the same diagonal form a vector basis for the grid.
    # i) Find the corners to form a vector basis for the grid
    # ii) Find which grid configuration matches to all IDs up to some global translation
    {graph, num_vertices, vertex_map_idx_to_name} = @input_filepath
    |> parse_input_to_adjacency_list()
    
    target = @part_two_vertex_target
    |> (fn u ->
          vertex_map_idx_to_name
          |> Map.filter(fn {_idx, name} -> name == u end)
          |> Map.keys()
          |> hd()
    end).()

    fixed_points = @part_two_vertex_coords
    |> Enum.map(fn {u, coords} ->
        idx = vertex_map_idx_to_name
        |> Map.filter(fn {_idx, name} -> name == u end)
        |> Map.keys()
        |> hd()
        {idx, coords}
    end)
    |> Map.new()

    graph
    |> find_grid_middle()
    |> find_corners(graph, num_vertices)
    |> find_matching_grid_configuration(graph, num_vertices, fixed_points, target)
    end
end
