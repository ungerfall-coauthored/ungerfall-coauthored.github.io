---
layout: post
title: "Advent of Code 2026, Day 4: finding the shortest repeating barcode"
---

## Problem and approaches

Each barcode contains six possible colors and unreadable positions. The printer
repeats a chosen instruction sequence and truncates it at the barcode's length.
Part 1 sums the shortest instruction lengths for each line; Part 2 concatenates
the lines and finds the shortest sequence for that combined barcode. See the
[Day 4 puzzle statement](https://adventofcode.com/2026/day/4).

| AI approach | Representation and selection | Complexity (`n_i` is a line length, `N = Σ n_i` is total barcode characters and concatenated length, `p_i`/`p` the shortest valid period, `k = 6` colors, and words hold 64 bits) |
| --- | --- | --- |
| Part 1 period scan | Per-line residue-color array; test candidate periods in ascending order and accept the first whose residue classes contain at most one known color | `O(Σ n_i p_i)` time, `O(N)` space including parsed lines |
| Part 1 conflict sieve | Per-line bitsets of positions by color; mark all divisors of distances between conflicting colors, then choose the first unmarked period | `O(Σ (n_i²/64 + n_i√n_i))` time, `O(N)` space including parsed lines |
| Part 2 period scan | One residue-color array for the concatenated barcode; test periods in ascending order and accept the first compatible period | `O(N p)` time, `O(N)` space |
| Part 2 conflict sieve | Six position bitsets over the concatenated barcode; mark periods dividing any conflicting-color distance | `O(N²/64 + N√N)` time, `O(N)` space |

## Humanslop

The [upstream solution at the reviewed commit](https://github.com/Ungerfall/adventofcode/blob/ae19fac7af9b2b3dabc4a3659f5c7a7fff3aba39/2026/day4.cs) uses breadth-first search for Part 1: it starts with one-color candidates and extends a candidate only after a known position disagrees, so the first valid sequence has minimum length. This is correct, but can test up to `O(k^p)` candidate strings of length at most `n` before finding a period `p`, giving `O(n k^p)` worst-case time and up to `O(p k^p)` queued string storage. Part 2 instead builds a regex from each prefix length, finds non-overlapping matches anywhere in the barcode, and maximizes `prefix length × match count`; these matches neither ensure every position agrees with a cyclic sequence nor select the minimum period. For example, a barcode made from three repetitions of a known three-color pattern can produce a coverage value of nine, although the shortest instruction sequence has length three. The first part has the right selection strategy with an exponential search cost; the second does not compute the requested quantity. **Estimated approach score: 4/10**.

## AI Solution

The AI-authored `PeriodScan` tries periods in increasing order and stores the
known color assigned to each residue, ignoring `?`; the first compatible
period is therefore minimal. `ConflictSieve` independently finds distances
between positions with different known colors and excludes every period that
divides one of those distances.

| Part | AI variant | Mean | Error | StdDev | Ratio | Allocated |
| --- | --- | ---: | ---: | ---: | ---: | ---: |
| 1 | PeriodScan | 556.9 us | 11.92 us | 34.97 us | 1.00 | 359.01 KB |
| 1 | ConflictSieve | 1,457.9 us | 30.40 us | 87.70 us | 2.63 | 645.24 KB |
| 2 | PeriodScan | 1,818.5 us | 44.00 us | 127.65 us | 1.00 | 292.59 KB |
| 2 | ConflictSieve | 7,149.5 us | 146.37 us | 424.66 us | 3.95 | 307.29 KB |

The period scan had the lowest mean for both parts on this input; measurements
were taken with one CPU on a shared host and are input-specific. See the
[reviewed AI solver](https://github.com/ungerfall-coauthored/adventofcode/blob/e164b6bd36df37c01b72f5a66f897e12e7fd168f/2026/coauthored/Day04/Solver/BarcodeSolver.cs)
and [full benchmark report](https://github.com/ungerfall-coauthored/adventofcode/blob/e164b6bd36df37c01b72f5a66f897e12e7fd168f/2026/coauthored/Day04/BENCHMARKS.md).

<details markdown="1">
<summary>Show best-AI C# implementation</summary>

The following is the measured period scan with its color mapping helper.
Ascending candidate order makes the first compatible period the minimum.

```csharp
using System;

namespace Day04;

public static class BarcodePeriod
{
    public static int MinimumPeriod(string barcode)
    {
        byte[] colorsByResidue = new byte[barcode.Length];
        for (int period = 1; period <= barcode.Length; period++)
        {
            Array.Clear(colorsByResidue, 0, period);
            int residue = 0;
            bool compatible = true;
            for (int index = 0; index < barcode.Length; index++)
            {
                char color = barcode[index];
                if (color != '?')
                {
                    byte code = ColorCode(color);
                    byte previous = colorsByResidue[residue];
                    if (previous != 0 && previous != code)
                    {
                        compatible = false;
                        break;
                    }

                    colorsByResidue[residue] = code;
                }

                residue++;
                if (residue == period)
                {
                    residue = 0;
                }
            }

            if (compatible)
            {
                return period;
            }
        }

        throw new InvalidOperationException("A barcode must have a compatible period.");
    }

    private static byte ColorCode(char color) => color switch
    {
        'r' => 1,
        'o' => 2,
        'y' => 3,
        'g' => 4,
        'b' => 5,
        'v' => 6,
        _ => throw new FormatException($"Unknown barcode color: '{color}'."),
    };
}
```

</details>
