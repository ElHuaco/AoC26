defmodule DustyShed do
  @moduledoc """
  Identify the top three most common IDs in the list and return their multiplication
  """

  defp identify_ids(most_frequent?) do
    order = if most_frequent? do :desc else :asc end
    File.stream!("input.txt", [:trim_bom, encoding: :utf8])
    |> Stream.map(&(String.trim/1))
    |> Stream.map(&String.to_integer/1)
    |> Enum.reduce(%{}, fn x, acc -> Map.update(acc, x, 1, &(&1 + 1)) end) # Enum.frequencies()
    |> Map.to_list()
    |> Enum.sort_by(fn {_k, v} -> v end, order)
    |> Enum.take(3)
    |> Enum.reduce(1, fn {id, _count}, acc -> acc * id end)
  end

  @spec identify_most_frequent_ids() :: integer()
  def identify_most_frequent_ids() do
    identify_ids(true)
  end

  @spec identify_least_frequent_ids() :: integer()
  def identify_least_frequent_ids() do
    identify_ids(false)
  end
end
