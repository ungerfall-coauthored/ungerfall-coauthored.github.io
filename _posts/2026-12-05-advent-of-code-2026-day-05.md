---
layout: post
title: "Advent of Code 2026, Day 5: reachable microwave values"
---

## Problem and approaches

The microwave starts at zero and offers buttons that append digits, multiply,
divide, replace digits, convert to octal, or remove a digit. Part 1 sums values
reachable in at most three presses; Part 2 considers any number of presses, but
a button that would exceed four display digits has no effect. See the [Day 5
puzzle statement](https://adventofcode.com/2026/day/5).

| Part and approach | Representation and selection | Complexity (`b` buttons; `R₃` values reachable within three presses; `V = 10,000` display values; `R` part 2 reachable values; `W = ceil(V/64)` bitset words; `D` breadth-first layers) |
| --- | --- | --- |
| Part 1 queue | `BigInteger` states, FIFO queue with depth, and a visited set; sum each newly reached value before depth 3 | `O(bR₃)` button applications plus arbitrary-precision operation cost; `O(R₃)` space |
| Part 1 hash-set frontiers | `BigInteger` states and hash sets per depth, with a global visited set; expand three layers | `O(bR₃)` button applications plus arbitrary-precision operation cost; `O(R₃)` space |
| Part 2 dense queue | Dense visited and depth arrays plus an integer queue; breadth-first search of the full capped state graph | `O(V + bR)` time; `O(V)` space |
| Part 2 bitset frontier | Packed visited and per-layer bitsets; enumerate each set state and apply every button | `O(WD + bR)` time; `O(W)` space |

## Humanslop

The [upstream solution at the reviewed commit](https://github.com/Ungerfall/adventofcode/blob/2e2da4317f294a37813bc8d88a2ac40d94fbeb89/2026/day5.cs) uses breadth-first search and a hash set in both parts, marking each newly reached value before enqueueing it. Part 1 limits expansion to three presses; Part 2 maps any attempted value above 9,999 back to the current value, leaving a finite graph of at most 10,000 states. This selection strategy is exact and takes `O(bR)` button applications with `O(R)` visited storage, making it a strong fit for both the shallow search and the small capped domain. Dense arrays or a bitset can reduce membership-storage overhead in Part 2, but the hash set stores only reached states and keeps the implementation direct. The Part 1 `int` arithmetic assumes intermediate values fit its range; that holds for the supplied buttons, though a larger operand domain would need arbitrary-precision values. **Estimated approach score: 10/10**.

## AI Solution

The AI-authored Part 1 queue uses `BigInteger` states and a depth-limited BFS; Part 2 uses a dense queue for the finite four-digit state space and treats out-of-range transitions as self-loops. Hash-set frontiers and a packed-bit frontier are alternative representations. The queue variants had the lowest mean in the corrected run, although the Part 1 measurements were noisy.

| Part | Variant | Mean | Error | StdDev | Allocated |
| --- | --- | ---: | ---: | ---: | ---: |
| 1 | Queue | 9.694 us | 0.7751 us | 2.285 us | 11.74 KB |
| 1 | HashSet | 10.399 us | 0.8284 us | 2.443 us | 11.5 KB |
| 2 | DenseQueue | 1,146.176 us | 78.3320 us | 230.964 us | 49.91 KB |
| 2 | BitsetFrontier | 1,495.286 us | 77.9549 us | 229.852 us | 4.79 KB |

The bounded queue is the measured default for both parts; the bitset trades slower observed Part 2 time for lower allocation, and the shared WSL measurements are input-specific. See the [reviewed AI solver](https://github.com/ungerfall-coauthored/adventofcode/blob/2aacca388ad39ee33d6ba27f4cd3b3350cc46af0/2026/coauthored/Day05/Solver/MicrowaveSolver.cs) and [full benchmark report](https://github.com/ungerfall-coauthored/adventofcode/blob/2aacca388ad39ee33d6ba27f4cd3b3350cc46af0/2026/coauthored/Day05/BENCHMARKS.md).

<details markdown="1">
<summary>Show best-AI C# implementation</summary>

The listing contains the measured queue variants and their shared button
parsing and transition helpers.

```csharp
using System;
using System.Collections.Generic;
using System.Globalization;
using System.Numerics;

namespace Day05;

public static class MicrowaveSolver
{
    private const int ScreenMaximum = 9_999;

    public static BigInteger Part1Queue(string input)
    {
        Button[] buttons = ParseButtons(input);
        HashSet<BigInteger> visited = [BigInteger.Zero];
        Queue<(BigInteger State, int Depth)> queue = new();
        queue.Enqueue((BigInteger.Zero, 0));
        BigInteger sum = BigInteger.Zero;
        while (queue.TryDequeue(out var current))
        {
            if (current.Depth == 3)
            {
                continue;
            }

            foreach (Button button in buttons)
            {
                BigInteger next = ApplyUnbounded(button, current.State);
                if (visited.Add(next))
                {
                    queue.Enqueue((next, current.Depth + 1));
                    sum += next;
                }
            }
        }

        return sum;
    }

    public static long Part2DenseQueue(string input) =>
        DenseBreadthFirstSearch(ParseButtons(input), maximumPresses: -1);

    private static long DenseBreadthFirstSearch(Button[] buttons, int maximumPresses)
    {
        bool[] visited = new bool[ScreenMaximum + 1];
        byte[] depth = new byte[ScreenMaximum + 1];
        int[] queue = new int[ScreenMaximum + 1];
        int head = 0;
        int tail = 1;
        queue[0] = 0;
        visited[0] = true;
        long sum = 0;

        while (head < tail)
        {
            int state = queue[head++];
            if (maximumPresses >= 0 && depth[state] == maximumPresses)
            {
                continue;
            }

            foreach (Button button in buttons)
            {
                int next = Apply(button, state);
                if (!visited[next])
                {
                    visited[next] = true;
                    if (maximumPresses >= 0)
                    {
                        depth[next] = (byte)(depth[state] + 1);
                    }

                    queue[tail++] = next;
                    sum += next;
                }
            }
        }

        return sum;
    }

    private static Button[] ParseButtons(string input)
    {
        ArgumentNullException.ThrowIfNull(input);
        string[] tokens = input.Split((char[]?)null, StringSplitOptions.RemoveEmptyEntries);
        if (tokens.Length == 0)
        {
            throw new FormatException("Input must contain at least one button.");
        }

        Button[] buttons = new Button[tokens.Length];
        for (int index = 0; index < tokens.Length; index++)
        {
            string token = tokens[index];
            if (token.Length < 3 || token[0] != '[' || token[^1] != ']')
            {
                throw new FormatException($"Invalid button '{token}'.");
            }

            ReadOnlySpan<char> label = token.AsSpan(1, token.Length - 2);
            if (label.SequenceEqual("oct"))
            {
                buttons[index] = new Button(ButtonKind.Octal, 0, 0);
            }
            else if (label.SequenceEqual("bksp"))
            {
                buttons[index] = new Button(ButtonKind.Backspace, 0, 0);
            }
            else if (label[0] == '*')
            {
                buttons[index] = new Button(ButtonKind.Multiply, ParseNonNegative(label[1..], token), 0);
            }
            else if (label[0] == '/')
            {
                BigInteger divisor = ParseNonNegative(label[1..], token);
                if (divisor == 0)
                {
                    throw new FormatException($"Button '{token}' cannot divide by zero.");
                }

                buttons[index] = new Button(ButtonKind.Divide, divisor, 0);
            }
            else
            {
                int arrow = label.IndexOf("->", StringComparison.Ordinal);
                if (arrow >= 0)
                {
                    if (label[(arrow + 2)..].IndexOf("->", StringComparison.Ordinal) >= 0)
                    {
                        throw new FormatException($"Invalid replacement button '{token}'.");
                    }

                    string from = ParseReplacement(label[..arrow], token);
                    string to = ParseReplacement(label[(arrow + 2)..], token);
                    buttons[index] = new Button(
                        ButtonKind.Replace,
                        from.Length == 1 ? from[0] - '0' : 0,
                        to.Length == 1 ? to[0] - '0' : 0,
                        from: from,
                        to: to);
                }
                else
                {
                    buttons[index] = new Button(ButtonKind.Append, ParseNonNegative(label, token), 0, label.Length);
                }
            }
        }

        return buttons;
    }

    private static BigInteger ParseNonNegative(ReadOnlySpan<char> value, string token) =>
        BigInteger.TryParse(value, NumberStyles.None, CultureInfo.InvariantCulture, out BigInteger parsed)
            ? parsed
            : throw new FormatException($"Invalid number in button '{token}'.");

    private static string ParseReplacement(ReadOnlySpan<char> value, string token)
    {
        if (value.IsEmpty)
        {
            throw new FormatException($"Invalid replacement button '{token}'.");
        }

        foreach (char digit in value)
        {
            if (digit is < '0' or > '9')
            {
                throw new FormatException($"Invalid replacement button '{token}'.");
            }
        }

        return value.ToString();
    }

    private static int Apply(Button button, int state) =>
        button.Kind switch
        {
            ButtonKind.Append => Append(state, button.First, button.Digits),
            ButtonKind.Multiply => KeepWithinScreen((long)state * button.First, state),
            ButtonKind.Divide => state / button.First,
            ButtonKind.Replace => button.From.Length == 1 && button.To.Length == 1
                ? ReplaceDigits(state, button.First, button.Second)
                : ReplaceCapped(state, button.From, button.To),
            ButtonKind.Octal => ToOctalDigits(state),
            ButtonKind.Backspace => state / 10,
            _ => throw new InvalidOperationException("Unknown button kind."),
        };

    private static int Append(int state, int value, int digits)
    {
        int scale = digits >= 4 ? 10_000 : (int)Math.Pow(10, digits);
        long appended = state == 0 ? value : (state * scale) + value;
        return KeepWithinScreen(appended, state);
    }

    private static BigInteger ApplyUnbounded(Button button, BigInteger state) =>
        button.Kind switch
        {
            ButtonKind.Append => state.IsZero
                ? button.Operand
                : (state * BigInteger.Pow(10, button.Digits)) + button.Operand,
            ButtonKind.Multiply => state * button.Operand,
            ButtonKind.Divide => state / button.Operand,
            ButtonKind.Replace => BigInteger.Parse(
                state.ToString(CultureInfo.InvariantCulture).Replace(
                    button.From, button.To, StringComparison.Ordinal),
                CultureInfo.InvariantCulture),
            ButtonKind.Octal => ToOctalDigitsUnbounded(state),
            ButtonKind.Backspace => state / 10,
            _ => throw new InvalidOperationException("Unknown button kind."),
        };

    private static BigInteger ToOctalDigitsUnbounded(BigInteger state)
    {
        BigInteger result = BigInteger.Zero;
        BigInteger place = BigInteger.One;
        while (state > 0)
        {
            result += (state % 8) * place;
            state /= 8;
            place *= 10;
        }

        return result;
    }

    private static int ReplaceCapped(int state, string from, string to)
    {
        string replaced = state.ToString(CultureInfo.InvariantCulture)
            .Replace(from, to, StringComparison.Ordinal);
        BigInteger result = BigInteger.Parse(replaced, CultureInfo.InvariantCulture);
        return result <= ScreenMaximum ? (int)result : state;
    }

    private static int ReplaceDigits(int state, int from, int to)
    {
        int result = 0;
        int place = 1;
        do
        {
            int digit = state % 10;
            result += (digit == from ? to : digit) * place;
            state /= 10;
            place *= 10;
        }
        while (state != 0);

        return result;
    }

    private static int ToOctalDigits(int state)
    {
        int original = state;
        int result = 0;
        int place = 1;
        do
        {
            result += (state & 7) * place;
            state >>= 3;
            place *= 10;
        }
        while (state != 0);

        return KeepWithinScreen(result, original);
    }

    private static int KeepWithinScreen(long value, int unchanged) =>
        value <= ScreenMaximum ? (int)value : unchanged;

    private enum ButtonKind : byte
    {
        Append,
        Multiply,
        Divide,
        Replace,
        Octal,
        Backspace,
    }

    private readonly record struct Button
    {
        public Button(ButtonKind kind, BigInteger operand, int second, int digits = 0, string from = "", string to = "")
        {
            Kind = kind;
            Operand = operand;
            First = (int)BigInteger.Min(operand, ScreenMaximum + 1);
            Second = second;
            Digits = digits;
            From = from;
            To = to;
        }

        public ButtonKind Kind { get; }
        public BigInteger Operand { get; }
        public int First { get; }
        public int Second { get; }
        public int Digits { get; }
        public string From { get; }
        public string To { get; }
    }
}
```

</details>
