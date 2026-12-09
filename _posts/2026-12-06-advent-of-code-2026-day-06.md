---
layout: post
title: "Advent of Code 2026, Day 6: airfield light grid"
---

## Problem and approaches

The airfield lights form a square grid, but the manual lists only wires: each line names a light and some lights it is connected to, in any order and from either end. Part 1 asks for the ID of the light in the middle of the grid. Part 2 gives required coordinates for three lights; after rotating and flipping the grid to satisfy them, it asks for the coordinates of another light. See the [Day 6 puzzle statement](https://adventofcode.com/2026/day/6).

| Part and approach | Representation and selection | Complexity (`V` lights; `N = sqrt(V)` grid side; at most `2V` wires; the three anchors are constant) |
| --- | --- | --- |
| Part 1 hash layers | `Dictionary<int, HashSet<int>>`; repeatedly remove every light with fewer than four remaining neighbors until one remains | `O(V * N)` expected time; `O(V)` space |
| Part 1 boundary BFS | Flat neighbor arrays; one multi-source breadth-first search inward from the lights with fewer than four wires; the final level holds the middle light alone | `O(V)` time and space |
| Part 1 corner distances | Flat arrays; breadth-first searches from two corners that share a side; the middle is the only light `N - 1` steps from both | `O(V)` time and space |
| Part 2 hash BFS | Hash sets and dictionaries; searches from two corners give each light's position, then the eight lattice symmetries are tested against the anchors | `O(V)` expected time and space |
| Part 2 corner BFS | The same corner-distance positions on flat arrays | `O(V)` time and space |
| Part 2 row sweep | Flat arrays; walk one side from a corner, build each next row from the unplaced neighbors above, verify every wire, then test the eight symmetries | `O(V)` time and space |

## Humanslop

The [upstream solution at the reviewed commit](https://github.com/Ungerfall/adventofcode/blob/880686061a8e829ca8bdcaf1b55fbcfcb7669b70/2026/day6.cs) builds a symmetric `Dictionary<int, HashSet<int>>` adjacency in both parts. Part 1 searches breadth-first from one corner (a light with two wires), takes the lights at half the largest distance as one diagonal, searches from a corner that is not opposite the first, and returns the first light on both diagonals; this is the two-corner-distance idea, linear in the lights, and it relies on exactly four corners and an odd side, because an even side has no light on both diagonals. Part 2 searches once from the light to locate, reads its graph distances to lights 1, 2, and 3, which equal Manhattan distances on a complete grid, and intersects the three diamonds of lattice points at those distances around the anchor coordinates. That never reconstructs the orientation and needs one search where the AI variants need two corner searches or a sweep, but distances to three non-collinear anchors can still leave several lattice points (a target beyond all anchors in both axes keeps the same distances along a diagonal segment), so a single result is a property of the supplied anchors rather than of the algorithm. Neither part validates that the input is a square grid, and Part 2 does not check the anchors against it: if the diamonds share no point, the result is an empty set rather than an error. **Estimated approach score: 8/10**, since both parts are linear in the lights and Part 1 is as suitable as the best AI approach, while Part 2 depends on a unique intersection that fitting a rotation or reflection does not.

## AI Solution

The AI-authored solutions parse the wires into flat arrays (lights numbered by first appearance, four neighbor slots each, a direct-address table for IDs below 2^20 and a dictionary beyond it) and check that the light count, wire count, and degree profile fit a square grid. Part 1 (`BoundaryBfs`) runs one multi-source breadth-first search inward from every light with fewer than four wires; on an odd-sided grid the middle light is alone in the last level. Part 2 (`RowSweep`) walks one side from a corner, builds each next row from the single unplaced neighbor of the light above, verifies that every wire joins cells one step apart, then tries the eight rotations and reflections of the lattice to fit the anchors and maps the requested light, rejecting inconsistent or ambiguous anchors. Hash-set baselines and corner-distance variants are alternatives.

| Part | Variant | Mean | Error | StdDev | Allocated |
| --- | --- | ---: | ---: | ---: | ---: |
| 1 | HashLayers | 658.412 us | 18.8793 us | 54.4711 us | 610.88 KB |
| 1 | BoundaryBfs | 123.371 us | 3.5447 us | 10.3961 us | 124.38 KB |
| 1 | CornerDistances | 145.247 us | 4.0162 us | 11.7155 us | 135.89 KB |
| 2 | HashBfs | 544.653 us | 35.4723 us | 104.5909 us | 655.33 KB |
| 2 | CornerBfs | 200.225 us | 12.3040 us | 36.0855 us | 135.98 KB |
| 2 | RowSweep | 211.334 us | 15.8484 us | 46.7293 us | 124.84 KB |

The table lists parse-and-solve means. `BoundaryBfs` had the lowest mean and allocation for Part 1. For Part 2 the two flat-array variants were tied within their errors, and `RowSweep` is the recommended one because it allocated less when solving pre-parsed data and is the only variant that verifies every wire; the Part 2 parse-and-solve measurements were noisy, and all results are input-specific measurements from shared WSL hardware. See the [reviewed AI solver](https://github.com/ungerfall-coauthored/adventofcode/blob/69b96c87fad514dc6405856fc1f92bb654952e5a/2026/coauthored/Day06/Solver/LightGridSolver.cs) and the [full benchmark report](https://github.com/ungerfall-coauthored/adventofcode/blob/69b96c87fad514dc6405856fc1f92bb654952e5a/2026/coauthored/Day06/BENCHMARKS.md).

<details markdown="1">
<summary>Show best-AI C# implementation</summary>

The listing contains the recommended `Part1BoundaryBfs` and `Part2RowSweep` with the parser, graph, shape checks, and orientation resolver they use, extracted from the reviewed solver; the measurements above were taken on the full solver. It compiles with the repository's settings: C# 14, nullable references, and checked arithmetic.

```csharp
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;

namespace Day06;

public readonly record struct Point(int X, int Y);

public readonly record struct Anchor(int Id, Point Position);

public static class LightGridSolver
{
    private static InvalidOperationException NotAGrid => GridShape.NotAGrid();

    /// <summary>Flat arrays, one breadth-first search inward from the border. O(V) time and space.</summary>
    public static int Part1BoundaryBfs(string input) => Part1BoundaryBfs(LightGraph.Parse(input));

    // The outer ring is every light with fewer than four wires. A multi-source search inward reaches the
    // middle light last, alone in the final level, because its distance to the border, (side - 1) / 2,
    // is attained nowhere else on an odd-sided grid.
    public static int Part1BoundaryBfs(LightGraph graph)
    {
        GridShape.RequireOddSide(graph.Side);
        int[] queue = new int[graph.Count];
        bool[] seen = new bool[graph.Count];
        int tail = 0;
        for (int index = 0; index < graph.Count; index++)
        {
            if (graph.Degree(index) < LightGraph.MaxDegree)
            {
                seen[index] = true;
                queue[tail++] = index;
            }
        }

        int head = 0;
        int levelStart = 0;
        int levelEnd = 0;
        while (head < tail)
        {
            levelStart = head;
            levelEnd = tail;
            while (head < levelEnd)
            {
                foreach (int neighbor in graph.Neighbors(queue[head++]))
                {
                    if (!seen[neighbor])
                    {
                        seen[neighbor] = true;
                        queue[tail++] = neighbor;
                    }
                }
            }
        }

        if (tail != graph.Count || levelEnd - levelStart != 1)
        {
            throw NotAGrid;
        }

        return graph.IdOf(queue[levelStart]);
    }

    /// <summary>Flat arrays, a boundary walk plus a row-by-row sweep without a queue. O(V) time and space.</summary>
    public static Point Part2RowSweep(string input, ReadOnlySpan<Anchor> anchors, int lightId) =>
        Part2RowSweep(LightGraph.Parse(input), anchors, lightId);

    // Walk one side from a corner to learn the first row; each light of the next row is then the only
    // not-yet-placed neighbor of the light above it. The result is verified: every wire must join two
    // cells one step apart, and with 2 * side * (side - 1) distinct wires that is exactly the grid.
    public static Point Part2RowSweep(LightGraph graph, ReadOnlySpan<Anchor> anchors, int lightId)
    {
        GridShape.RequireAnchors(anchors);
        int[] anchorIndexes = RequireLights(graph, anchors);
        int lightIndex = RequireLight(graph, lightId);

        int[] cells = LayOutRows(graph);
        Point[] frame = new Point[anchors.Length];
        for (int index = 0; index < anchors.Length; index++)
        {
            frame[index] = CellPoint(cells[anchorIndexes[index]]);
        }

        return Orientation.Resolve(anchors, frame, CellPoint(cells[lightIndex]));
    }

    private static int[] RequireLights(LightGraph graph, ReadOnlySpan<Anchor> anchors)
    {
        int[] indexes = new int[anchors.Length];
        for (int index = 0; index < anchors.Length; index++)
        {
            indexes[index] = RequireLight(graph, anchors[index].Id);
        }

        return indexes;
    }

    private static int RequireLight(LightGraph graph, int id)
    {
        int index = graph.IndexOf(id);
        return index >= 0 ? index : throw GridShape.UnknownLight(id);
    }

    // Packs (row, column) into one int; a side never exceeds 46,340 because the light count is an int.
    private static int Cell(int row, int column) => (row << 16) | column;

    private static Point CellPoint(int cell) => new(cell & 0xFFFF, cell >>> 16);

    private static int[] LayOutRows(LightGraph graph)
    {
        int side = graph.Side;
        int[] cells = new int[graph.Count];
        bool[] placed = new bool[graph.Count];
        int[] row = new int[side];
        int[] nextRow = new int[side];

        int corner = 0;
        while (graph.Degree(corner) != 2)
        {
            corner++;
        }

        row[0] = corner;
        placed[corner] = true;
        int previous = corner;
        int current = graph.Neighbors(corner)[0];
        for (int column = 1; column < side; column++)
        {
            if (placed[current])
            {
                throw NotAGrid;
            }

            row[column] = current;
            placed[current] = true;
            cells[current] = Cell(0, column);
            if (column == side - 1)
            {
                break;
            }

            int following = -1;
            foreach (int neighbor in graph.Neighbors(current))
            {
                if (neighbor != previous && graph.Degree(neighbor) < LightGraph.MaxDegree)
                {
                    if (following >= 0)
                    {
                        throw NotAGrid;
                    }

                    following = neighbor;
                }
            }

            previous = current;
            current = following >= 0 ? following : throw NotAGrid;
        }

        if (graph.Degree(row[side - 1]) != 2)
        {
            throw NotAGrid;
        }

        for (int rowIndex = 1; rowIndex < side; rowIndex++)
        {
            for (int column = 0; column < side; column++)
            {
                int below = -1;
                foreach (int neighbor in graph.Neighbors(row[column]))
                {
                    if (!placed[neighbor])
                    {
                        if (below >= 0)
                        {
                            throw NotAGrid;
                        }

                        below = neighbor;
                    }
                }

                if (below < 0)
                {
                    throw NotAGrid;
                }

                placed[below] = true;
                cells[below] = Cell(rowIndex, column);
                nextRow[column] = below;
            }

            (row, nextRow) = (nextRow, row);
        }

        for (int index = 0; index < graph.Count; index++)
        {
            Point from = CellPoint(cells[index]);
            foreach (int neighbor in graph.Neighbors(index))
            {
                Point to = CellPoint(cells[neighbor]);
                if (Math.Abs(from.X - to.X) + Math.Abs(from.Y - to.Y) != 1)
                {
                    throw NotAGrid;
                }
            }
        }

        return cells;
    }
}

/// <summary>
/// Finds the rotation or reflection of the square lattice (one of its eight symmetries) followed by the
/// translation that places the anchor lights at their required coordinates, then maps another light.
/// </summary>
public static class Orientation
{
    // x' = a*x + b*y and y' = c*x + d*y for the four rotations and four reflections.
    private static readonly (int A, int B, int C, int D)[] Symmetries =
    [
        (1, 0, 0, 1),
        (0, -1, 1, 0),
        (-1, 0, 0, -1),
        (0, 1, -1, 0),
        (-1, 0, 0, 1),
        (1, 0, 0, -1),
        (0, 1, 1, 0),
        (0, -1, -1, 0),
    ];

    /// <summary>
    /// Maps <paramref name="query"/> given the anchors' coordinates in an arbitrarily oriented
    /// <paramref name="frame"/> (<c>frame[i]</c> belongs to <c>anchors[i]</c>). Lattice spacing is one unit.
    /// Fails when no symmetry fits the anchors, or when several do and the answer would be ambiguous
    /// (for example anchors lying on one horizontal, vertical or diagonal line).
    /// </summary>
    public static Point Resolve(ReadOnlySpan<Anchor> anchors, ReadOnlySpan<Point> frame, Point query)
    {
        if (anchors.Length < 2 || anchors.Length != frame.Length)
        {
            throw new ArgumentException("Every anchor needs a frame coordinate, and at least two anchors are required.");
        }

        int matches = 0;
        Point answer = default;
        foreach ((int a, int b, int c, int d) in Symmetries)
        {
            Point origin = Apply(a, b, c, d, frame[0]);
            int shiftX = anchors[0].Position.X - origin.X;
            int shiftY = anchors[0].Position.Y - origin.Y;
            bool fits = true;
            for (int index = 1; index < anchors.Length && fits; index++)
            {
                Point mapped = Apply(a, b, c, d, frame[index]);
                fits = mapped.X + shiftX == anchors[index].Position.X &&
                       mapped.Y + shiftY == anchors[index].Position.Y;
            }

            if (!fits)
            {
                continue;
            }

            matches++;
            Point moved = Apply(a, b, c, d, query);
            answer = new Point(moved.X + shiftX, moved.Y + shiftY);
        }

        return matches switch
        {
            1 => answer,
            0 => throw new InvalidOperationException(
                "No rotation or reflection places the anchor lights at the requested coordinates."),
            _ => throw new InvalidOperationException(
                "The anchor lights do not determine a unique orientation of the grid."),
        };
    }

    private static Point Apply(int a, int b, int c, int d, Point point) =>
        new((a * point.X) + (b * point.Y), (c * point.X) + (d * point.Y));
}

/// <summary>
/// The wires as flat arrays: lights are numbered 0..Count-1 in order of first appearance and each light
/// owns four neighbor slots (a grid light has at most four wires). Duplicate wires are merged.
/// </summary>
public sealed class LightGraph
{
    public const int MaxDegree = 4;

    private readonly int[] ids;
    private readonly int[] neighbors;
    private readonly byte[] degrees;

    private LightGraph(int[] ids, int[] neighbors, byte[] degrees, int count, int side)
    {
        this.ids = ids;
        this.neighbors = neighbors;
        this.degrees = degrees;
        Count = count;
        Side = side;
    }

    public int Count { get; }

    /// <summary>Lights per side of the square grid; validated from the light count and degree profile.</summary>
    public int Side { get; }

    public int IdOf(int index) => ids[index];

    public int Degree(int index) => degrees[index];

    public ReadOnlySpan<int> Neighbors(int index) => neighbors.AsSpan(index * MaxDegree, degrees[index]);

    /// <summary>Linear lookup, used only for the handful of requested lights; -1 when absent.</summary>
    public int IndexOf(int id) => ids.AsSpan(0, Count).IndexOf(id);

    public static LightGraph Parse(string input)
    {
        Builder builder = new(WireReader.EstimateLights(input));
        foreach (Wire wire in new WireReader(input))
        {
            builder.Connect(builder.GetOrAdd(wire.From), builder.GetOrAdd(wire.To));
        }

        return builder.Build();
    }

    private sealed class Builder(int capacity)
    {
        // Light IDs below this bound are looked up in a direct-address table (at most 4 MB); larger IDs
        // fall back to a dictionary, so any non-negative 32-bit ID is accepted.
        private const int DirectLimit = 1 << 20;

        private int[] direct = new int[64];
        private Dictionary<int, int>? sparse;
        private int[] ids = new int[capacity];
        private int[] neighbors = new int[capacity * MaxDegree];
        private byte[] degrees = new byte[capacity];
        private int count;
        private long wires;

        public int GetOrAdd(int id)
        {
            if (id >= DirectLimit)
            {
                sparse ??= [];
                ref int entry = ref CollectionsMarshal.GetValueRefOrAddDefault(sparse, id, out bool exists);
                if (!exists)
                {
                    entry = Add(id);
                }

                return entry;
            }

            if (id >= direct.Length)
            {
                Array.Resize(ref direct, Math.Min(Math.Max(direct.Length * 2, id + 1), DirectLimit));
            }

            int slot = direct[id];
            if (slot == 0)
            {
                slot = Add(id) + 1;
                direct[id] = slot;
            }

            return slot - 1;
        }

        public void Connect(int first, int second)
        {
            if (neighbors.AsSpan(first * MaxDegree, degrees[first]).Contains(second))
            {
                return;
            }

            if (degrees[first] == MaxDegree || degrees[second] == MaxDegree)
            {
                throw new InvalidOperationException("A light in a square grid has at most four wires.");
            }

            neighbors[(first * MaxDegree) + degrees[first]++] = second;
            neighbors[(second * MaxDegree) + degrees[second]++] = first;
            wires++;
        }

        public LightGraph Build()
        {
            int degree2 = 0;
            int degree3 = 0;
            int degree4 = 0;
            for (int index = 0; index < count; index++)
            {
                switch (degrees[index])
                {
                    case 2:
                        degree2++;
                        break;
                    case 3:
                        degree3++;
                        break;
                    case 4:
                        degree4++;
                        break;
                }
            }

            int side = GridShape.Validate(count, wires, degree2, degree3, degree4);
            return new LightGraph(ids, neighbors, degrees, count, side);
        }

        private int Add(int id)
        {
            if (count == ids.Length)
            {
                Grow();
            }

            ids[count] = id;
            return count++;
        }

        private void Grow()
        {
            int capacity = ids.Length * 2;
            Array.Resize(ref ids, capacity);
            Array.Resize(ref neighbors, capacity * MaxDegree);
            Array.Resize(ref degrees, capacity);
        }
    }
}

/// <summary>Cheap necessary conditions for "the wires form a square grid", shared by every variant.</summary>
internal static class GridShape
{
    /// <summary>
    /// Returns the side length of the square grid, or throws when the light count, wire count or
    /// degree profile (4 corners of degree 2, 4(side-2) edge lights of degree 3, (side-2)^2 inner
    /// lights of degree 4) is impossible for a grid.
    /// </summary>
    public static int Validate(int lights, long wires, int degree2, int degree3, int degree4)
    {
        int side = IntegerSquareRoot(lights);
        if (side < 2 || (long)side * side != lights)
        {
            throw new InvalidOperationException($"{lights} lights cannot form a square grid.");
        }

        long inner = (long)(side - 2) * (side - 2);
        if (degree2 != 4 ||
            degree3 != 4L * (side - 2) ||
            degree4 != inner ||
            wires != 2L * side * (side - 1))
        {
            throw NotAGrid();
        }

        return side;
    }

    public static InvalidOperationException NotAGrid() => new("The wires do not describe a square grid.");

    /// <summary>A grid has one middle light only when its side is odd.</summary>
    public static void RequireOddSide(int side)
    {
        if (side % 2 == 0)
        {
            throw new InvalidOperationException("A grid with an even side has no single middle light.");
        }
    }

    /// <summary>Requires at least two anchor lights with distinct IDs.</summary>
    public static void RequireAnchors(ReadOnlySpan<Anchor> anchors)
    {
        if (anchors.Length < 2)
        {
            throw new ArgumentException("At least two anchor lights are required.", nameof(anchors));
        }

        for (int first = 0; first < anchors.Length; first++)
        {
            for (int second = first + 1; second < anchors.Length; second++)
            {
                if (anchors[first].Id == anchors[second].Id)
                {
                    throw new ArgumentException($"Light {anchors[first].Id} is anchored more than once.", nameof(anchors));
                }
            }
        }
    }

    public static ArgumentException UnknownLight(int id) => new($"Light {id} does not exist.");

    private static int IntegerSquareRoot(int value)
    {
        int root = (int)Math.Sqrt(value);
        while ((long)root * root > value)
        {
            root--;
        }

        while ((long)(root + 1) * (root + 1) <= value)
        {
            root++;
        }

        return root;
    }
}

internal readonly record struct Wire(int From, int To);

/// <summary>
/// Streams the wires of an instruction manual (<c>ID-ID[,ID...]</c> per line) without allocating.
/// Surrounding whitespace and LF or CRLF line endings are accepted; blank interior lines,
/// missing or empty IDs, non-digits, IDs above <see cref="int.MaxValue"/> and self-wires are rejected.
/// </summary>
internal ref struct WireReader
{
    private ReadOnlySpan<char> remainingLines;
    private ReadOnlySpan<char> remainingTargets;
    private bool hasLines;
    private bool hasTargets;
    private int source;

    public WireReader(string input)
    {
        ReadOnlySpan<char> text = input.AsSpan().Trim();
        if (text.IsEmpty)
        {
            throw new FormatException("The input contains no wires.");
        }

        remainingLines = text;
        remainingTargets = default;
        hasLines = true;
        hasTargets = false;
        source = 0;
        Current = default;
    }

    public Wire Current { get; private set; }

    /// <summary>Upper bound of the wire listings, halved: a square grid has about two wires per light.</summary>
    public static int EstimateLights(string input)
    {
        ReadOnlySpan<char> text = input;
        int listings = text.Count('\n') + 1 + text.Count(',');
        return (listings / 2) + 4;
    }

    public readonly WireReader GetEnumerator() => this;

    public bool MoveNext()
    {
        if (!hasTargets)
        {
            if (!hasLines)
            {
                return false;
            }

            ReadLine();
        }

        int comma = remainingTargets.IndexOf(',');
        ReadOnlySpan<char> token;
        if (comma < 0)
        {
            token = remainingTargets;
            remainingTargets = default;
            hasTargets = false;
        }
        else
        {
            token = remainingTargets[..comma];
            remainingTargets = remainingTargets[(comma + 1)..];
        }

        int target = ParseId(token);
        if (target == source)
        {
            throw new FormatException($"Light {source} cannot be wired to itself.");
        }

        Current = new Wire(source, target);
        return true;
    }

    private void ReadLine()
    {
        int newline = remainingLines.IndexOf('\n');
        ReadOnlySpan<char> line;
        if (newline < 0)
        {
            line = remainingLines;
            remainingLines = default;
            hasLines = false;
        }
        else
        {
            line = remainingLines[..newline];
            remainingLines = remainingLines[(newline + 1)..];
        }

        line = line.TrimEnd('\r');
        int dash = line.IndexOf('-');
        if (dash < 0)
        {
            throw new FormatException("Each line must hold a light ID, a dash, and the connected light IDs.");
        }

        source = ParseId(line[..dash]);
        remainingTargets = line[(dash + 1)..];
        hasTargets = true;
    }

    // Digits only: at most ten of them, accumulated in a long, cannot overflow before the range check.
    private static int ParseId(ReadOnlySpan<char> text)
    {
        if (text.IsEmpty || text.Length > 10)
        {
            throw new FormatException("Light IDs must be non-negative 32-bit integers.");
        }

        long value = 0;
        foreach (char character in text)
        {
            // Wrapping is intended: characters below '0' become huge and fail the digit check.
            uint digit = unchecked((uint)(character - '0'));
            if (digit > 9)
            {
                throw new FormatException("Light IDs must be non-negative 32-bit integers.");
            }

            value = (value * 10) + digit;
        }

        if (value > int.MaxValue)
        {
            throw new FormatException("Light IDs must be non-negative 32-bit integers.");
        }

        return (int)value;
    }
}
```

</details>
