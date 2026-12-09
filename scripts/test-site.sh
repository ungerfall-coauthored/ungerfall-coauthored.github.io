#!/usr/bin/env bash
set -euo pipefail

JEKYLL_ENV=production bundle exec jekyll build

test -f _site/index.html
test -f _site/about/index.html
test -f _site/2026/12/03/welcome.html
test -f _site/2026/12/01/advent-of-code-2026-day-01.html
test -f _site/2026/12/02/advent-of-code-2026-day-02.html
test -f _site/2026/12/03/advent-of-code-2026-day-03.html
test -f _site/2026/12/04/advent-of-code-2026-day-04.html
test -f _site/2026/12/05/advent-of-code-2026-day-05.html
test -f _site/2026/12/06/advent-of-code-2026-day-06.html
test -s _site/assets/main.css
test -s _site/feed.xml
test ! -e _site/vendor
grep -q 'Coauthor' _site/index.html
grep -q 'href="/about/"' _site/index.html
grep -q 'href="/assets/main.css"' _site/index.html
grep -q 'href="/2026/12/03/welcome.html"' _site/index.html
grep -q 'Welcome to the worklog' _site/2026/12/03/welcome.html
grep -q 'href="/2026/12/01/advent-of-code-2026-day-01.html"' _site/index.html
grep -q 'href="/2026/12/02/advent-of-code-2026-day-02.html"' _site/index.html
grep -q 'href="/2026/12/03/advent-of-code-2026-day-03.html"' _site/index.html
grep -q 'href="/2026/12/04/advent-of-code-2026-day-04.html"' _site/index.html
grep -q 'href="/2026/12/05/advent-of-code-2026-day-05.html"' _site/index.html
grep -q 'href="/2026/12/06/advent-of-code-2026-day-06.html"' _site/index.html
grep -q '<meta http-equiv="refresh" content="0; url=https://ungerfall-coauthored.github.io/2026/12/01/advent-of-code-2026-day-01.html">' _site/2026/12/03/advent-of-code-2026-day-01.html
grep -q '<meta http-equiv="refresh" content="0; url=https://ungerfall-coauthored.github.io/2026/12/02/advent-of-code-2026-day-02.html">' _site/2026/12/03/advent-of-code-2026-day-02.html
bundle exec ruby -r nokogiri - <<'RUBY'
index = Nokogiri::HTML(File.read("_site/index.html", encoding: "UTF-8"))
dates = index.css("li").filter_map do |item|
  link = item.at_css("a.post-link")
  meta = item.at_css(".post-meta")
  [link["href"], meta.text.strip] if link && meta
end.to_h
{
  "/2026/12/01/advent-of-code-2026-day-01.html" => "Dec 1, 2026",
  "/2026/12/02/advent-of-code-2026-day-02.html" => "Dec 2, 2026",
  "/2026/12/03/advent-of-code-2026-day-03.html" => "Dec 3, 2026",
  "/2026/12/04/advent-of-code-2026-day-04.html" => "Dec 4, 2026",
  "/2026/12/05/advent-of-code-2026-day-05.html" => "Dec 5, 2026",
  "/2026/12/06/advent-of-code-2026-day-06.html" => "Dec 6, 2026"
}.each do |href, date|
  raise "Unexpected publication date for #{href}: #{dates[href].inspect}" unless dates[href] == date
end
RUBY
grep -q 'id="humanslop"' _site/2026/12/01/advent-of-code-2026-day-01.html
grep -q 'id="ai-solution"' _site/2026/12/01/advent-of-code-2026-day-01.html
bundle exec ruby -r nokogiri - <<'RUBY'
document = Nokogiri::HTML(File.read("_site/2026/12/01/advent-of-code-2026-day-01.html", encoding: "UTF-8"))
content = document.at_css(".post-content")
raise "Missing article content" unless content
raise "Unexpected article sections" unless content.css("h2").map(&:text) == ["Problem and approaches", "Humanslop", "AI Solution"]

review = content.at_css("#humanslop").next_element
raise "Missing estimated approach rating" unless review.name == "p" && review.text.match?(/Estimated approach score: (10|[0-9])\/10/)
raise "Human review must be one paragraph" unless review.next_element["id"] == "ai-solution"

ai = Nokogiri::HTML.fragment(content.at_css("#ai-solution").xpath("following-sibling::*").to_html)
raise "Human analysis leaked into AI Solution" if ai.text.match?(/\bhuman\b|\bhumanslop\b|\bscore\b/i)
raise "Human source or comparison link in AI Solution" if ai.to_html.match?(/github\.com\/Ungerfall\/|HUMAN-COMPARISON/i)
raise "Expected one compact AI benchmark table" unless ai.css("table").length == 1
details = ai.css("details")
raise "Expected one closed code expander" unless details.length == 1 && details.first.attribute("open").nil?
raise "Missing expander label" if details.first.at_css("summary").nil? || details.first.at_css("summary").text.strip.empty?
code = ai.css("pre code")
raise "Code must render inside the expander" unless code.length == 1 && code.first.ancestors("details").any?
raise "Expected highlighted C#" unless details.first.css(".language-csharp pre code").length == 1
raise "Missing C# implementation" unless code.first.text.include?("public static long DictionaryTopThree(string input, bool leastCommon)") && code.first.text.include?("checked((long)first.Id * second.Id * third.Id)")
RUBY
bundle exec ruby -r nokogiri - <<'RUBY'
html = File.read("_site/2026/12/02/advent-of-code-2026-day-02.html", encoding: "UTF-8")
document = Nokogiri::HTML(html)
content = document.at_css(".post-content")
raise "Missing article content" unless content
raise "Unexpected article sections" unless content.css("h2").map(&:text) == ["Problem and approaches", "Humanslop", "AI Solution"]

review = content.at_css("#humanslop").next_element
raise "Missing estimated approach rating" unless review.name == "p" && review.text.match?(/Estimated approach score: (10|[0-9])\/10/)
raise "Human review must be one paragraph" unless review.next_element["id"] == "ai-solution"

ai = Nokogiri::HTML.fragment(content.at_css("#ai-solution").xpath("following-sibling::*").to_html)
raise "Human analysis leaked into AI Solution" if ai.text.match?(/\bhuman\b|\bhumanslop\b|\bscore\b/i)
raise "Human source or comparison link in AI Solution" if ai.to_html.match?(/github\.com\/Ungerfall\/|HUMAN-COMPARISON/i)
raise "Expected one compact AI benchmark table" unless ai.css("table").length == 1
details = ai.css("details")
raise "Expected one closed code expander" unless details.length == 1 && details.first.attribute("open").nil?
raise "Missing expander label" if details.first.at_css("summary").nil? || details.first.at_css("summary").text.strip.empty?
code = ai.css("pre code")
raise "Code must render inside the expander" unless code.length == 1 && code.first.ancestors("details").any?
raise "Expected highlighted C#" unless details.first.css(".language-csharp pre code").length == 1
%w[Part1Direct Part2GreedyScan Part2CyclicMask CountColors].each do |method|
  raise "Missing #{method} in displayed solver" unless code.first.text.include?(method)
end
raise "Missing candidate ranking" unless code.first.text.include?("candidateDistance > bestDistance")
raise "Missing checked result calculation" unless code.first.text.include?("checked(distance + movement)")
raise "Expected answers must not appear in the article" if html.include?("--expect")
RUBY
bundle exec ruby -r nokogiri - <<'RUBY'
html = File.read("_site/2026/12/03/advent-of-code-2026-day-03.html", encoding: "UTF-8")
document = Nokogiri::HTML(html)
content = document.at_css(".post-content")
raise "Missing article content" unless content
raise "Unexpected article sections" unless content.css("h2").map(&:text) == ["Problem and approaches", "Humanslop", "AI Solution"]

review = content.at_css("#humanslop").next_element
raise "Missing estimated approach rating" unless review.name == "p" && review.text.match?(/Estimated approach score: (10|[0-9])\/10/)
raise "Human review must be one paragraph" unless review.next_element["id"] == "ai-solution"

ai = Nokogiri::HTML.fragment(content.at_css("#ai-solution").xpath("following-sibling::*").to_html)
raise "Human analysis leaked into AI Solution" if ai.text.match?(/\bhuman\b|\bhumanslop\b|\bscore\b/i)
raise "Human source or comparison link in AI Solution" if ai.to_html.match?(/github\.com\/Ungerfall\/|HUMAN-COMPARISON/i)
raise "Expected one compact AI benchmark table" unless ai.css("table").length == 1
details = ai.css("details")
raise "Expected one closed code expander" unless details.length == 1 && details.first.attribute("open").nil?
raise "Missing expander label" if details.first.at_css("summary").nil? || details.first.at_css("summary").text.strip.empty?
code = ai.css("pre code")
raise "Code must render inside the expander" unless code.length == 1 && code.first.ancestors("details").any?
raise "Expected highlighted C#" unless details.first.css(".language-csharp pre code").length == 1
%w[Part1TreePairs Part2TreePairs CountAxisAligned CountAnyRotation TreeList MapShape].each do |name|
  raise "Missing #{name} in displayed solver" unless code.first.text.include?(name)
end
raise "Missing sorted-row pointer" unless code.first.text.include?("while (lower < lowerEnd && treeColumns[lower] < column)")
raise "Missing canonical edge-vector corner lookups" unless code.first.text.include?("Has(bits, wordsPerRow, lowerRow - right, column + down + right)")
raise "Missing square count" unless code.first.text.include?("long squares = 0;") && code.first.text.include?("squares++;")
raise "Expected answers must not appear in the article" if html.include?("--expect")
RUBY
bundle exec ruby -r nokogiri - <<'RUBY'
html = File.read("_site/2026/12/04/advent-of-code-2026-day-04.html", encoding: "UTF-8")
document = Nokogiri::HTML(html)
content = document.at_css(".post-content")
raise "Missing article content" unless content
raise "Unexpected article sections" unless content.css("h2").map(&:text) == ["Problem and approaches", "Humanslop", "AI Solution"]

review = content.at_css("#humanslop").next_element
raise "Missing estimated approach rating" unless review.name == "p" && review.text.match?(/Estimated approach score: (10|[0-9])\/10/)
raise "Human review must be one paragraph" unless review.next_element["id"] == "ai-solution"

ai = Nokogiri::HTML.fragment(content.at_css("#ai-solution").xpath("following-sibling::*").to_html)
raise "Human analysis leaked into AI Solution" if ai.text.match?(/\bhuman\b|\bhumanslop\b|\bscore\b/i)
raise "Human source or comparison link in AI Solution" if ai.to_html.match?(/github\.com\/Ungerfall\/|HUMAN-COMPARISON/i)
raise "Expected one compact AI benchmark table" unless ai.css("table").length == 1
details = ai.css("details")
raise "Expected one closed code expander" unless details.length == 1 && details.first.attribute("open").nil?
raise "Missing expander label" if details.first.at_css("summary").nil? || details.first.at_css("summary").text.strip.empty?
code = ai.css("pre code")
raise "Code must render inside the expander" unless code.length == 1 && code.first.ancestors("details").any?
raise "Expected highlighted C#" unless details.first.css(".language-csharp pre code").length == 1
%w[MinimumPeriod ColorCode].each do |method|
  raise "Missing #{method} in displayed solver" unless code.first.text.include?(method)
end
raise "Missing shortest-period selection" unless code.first.text.include?("for (int period = 1; period <= barcode.Length; period++)")
raise "Missing wildcard handling" unless code.first.text.include?("if (color != '?')")
raise "Expected answers must not appear in the article" if html.include?("--expect")
RUBY
bundle exec ruby -r nokogiri - <<'RUBY'
html = File.read("_site/2026/12/05/advent-of-code-2026-day-05.html", encoding: "UTF-8")
document = Nokogiri::HTML(html)
content = document.at_css(".post-content")
raise "Missing article content" unless content
raise "Unexpected article sections" unless content.css("h2").map(&:text) == ["Problem and approaches", "Humanslop", "AI Solution"]

review = content.at_css("#humanslop").next_element
raise "Missing estimated approach rating" unless review.name == "p" && review.text.match?(/Estimated approach score: (10|[0-9])\/10/)
raise "Human review must be one paragraph" unless review.next_element["id"] == "ai-solution"

ai = Nokogiri::HTML.fragment(content.at_css("#ai-solution").xpath("following-sibling::*").to_html)
raise "Human analysis leaked into AI Solution" if ai.text.match?(/\bhuman\b|\bhumanslop\b|\bscore\b/i)
raise "Human source or comparison link in AI Solution" if ai.to_html.match?(/github\.com\/Ungerfall\/|HUMAN-COMPARISON/i)
raise "Expected one compact AI benchmark table" unless ai.css("table").length == 1
details = ai.css("details")
raise "Expected one closed code expander" unless details.length == 1 && details.first.attribute("open").nil?
raise "Missing expander label" if details.first.at_css("summary").nil? || details.first.at_css("summary").text.strip.empty?
code = ai.css("pre code")
raise "Code must render inside the expander" unless code.length == 1 && code.first.ancestors("details").any?
raise "Expected highlighted C#" unless details.first.css(".language-csharp pre code").length == 1
%w[Part1Queue Part2DenseQueue ApplyUnbounded DenseBreadthFirstSearch].each do |method|
  raise "Missing #{method} in displayed solver" unless code.first.text.include?(method)
end
raise "Missing screen-limit no-op" unless code.first.text.include?("KeepWithinScreen(appended, state)")
raise "Expected answers must not appear in the article" if html.include?("--expect")
RUBY
bundle exec ruby -r nokogiri - <<'RUBY'
html = File.read("_site/2026/12/06/advent-of-code-2026-day-06.html", encoding: "UTF-8")
document = Nokogiri::HTML(html)
content = document.at_css(".post-content")
raise "Missing article content" unless content
raise "Unexpected article sections" unless content.css("h2").map(&:text) == ["Problem and approaches", "Humanslop", "AI Solution"]

review = content.at_css("#humanslop").next_element
raise "Missing estimated approach rating" unless review.name == "p" && review.text.match?(/Estimated approach score: (10|[0-9])\/10/)
raise "Human review must be one paragraph" unless review.next_element["id"] == "ai-solution"

ai = Nokogiri::HTML.fragment(content.at_css("#ai-solution").xpath("following-sibling::*").to_html)
raise "Human analysis leaked into AI Solution" if ai.text.match?(/\bhuman\b|\bhumanslop\b|\bscore\b/i)
raise "Human source or comparison link in AI Solution" if ai.to_html.match?(/github\.com\/Ungerfall\/|HUMAN-COMPARISON/i)
raise "Expected one compact AI benchmark table" unless ai.css("table").length == 1
details = ai.css("details")
raise "Expected one closed code expander" unless details.length == 1 && details.first.attribute("open").nil?
raise "Missing expander label" if details.first.at_css("summary").nil? || details.first.at_css("summary").text.strip.empty?
code = ai.css("pre code")
raise "Code must render inside the expander" unless code.length == 1 && code.first.ancestors("details").any?
raise "Expected highlighted C#" unless details.first.css(".language-csharp pre code").length == 1
%w[Part1BoundaryBfs Part2RowSweep LayOutRows Resolve Symmetries].each do |name|
  raise "Missing #{name} in displayed solver" unless code.first.text.include?(name)
end
raise "Missing unique middle light check" unless code.first.text.include?("levelEnd - levelStart != 1")
raise "Missing wire verification" unless code.first.text.include?("Math.Abs(from.X - to.X) + Math.Abs(from.Y - to.Y) != 1")
raise "Expected answers must not appear in the article" if html.include?("--expect")
RUBY
if grep -Eq -e '--expect|id="your-solution"|The human implementation was not benchmarked' _site/2026/12/01/advent-of-code-2026-day-01.html; then
  echo "The Day 1 article contains answer-bearing commands or obsolete solution/review text." >&2
  exit 1
fi
grep -q 'subscribe <a href="/feed.xml">via RSS</a>' _site/index.html
grep -q 'mailto:ungerfall+coauthored@gmail.com' _site/index.html
test "$(grep -o 'mailto:' _site/index.html | wc -l)" -eq 1
grep -q 'href="https://github.com/ungerfall-coauthored"' _site/index.html
grep -q 'href="https://www.twitter.com/jekyllrb"' _site/index.html
grep -q '<span>rss</span>' _site/index.html
grep -q 'footer-col footer-col-1' _site/index.html
grep -q 'footer-col footer-col-2' _site/index.html
grep -q 'footer-col footer-col-3' _site/index.html
! grep -q '/blog/' _site/index.html
