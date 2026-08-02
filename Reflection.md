# Reflection — Assignment 1: Markdown Buddy

**Mohamed Hamid** · BDA400 / Data Science Tools and Techniques

> **AI Assistance Declaration:** I used Claude (Anthropic) to draft the README
> and the `.Rmd` in this repository and to check my Markdown syntax. Prompts
> used: "Explain what sections a good GitHub README for an R data analysis
> project should include."; "Revise the sections list so it's concise and uses
> Markdown headers and bullet formatting."; "Check the Markdown syntax for
> correctness and readability."; "Here's a summary of my R project: [project
> summary]. Generate a professional README.md file using Markdown."; "Add
> sections for Installation, Example Code, and License. Keep tone concise and
> professional."; "Review the Markdown for syntax errors and suggest 2
> improvements for clarity."; "Is the Markdown consistent with RMarkdown best
> practices?" The answers below are in my own words. I verified outputs using
> the GitHub Markdown preview and by knitting the `.Rmd` in RStudio. All final
> calculations are done by myself. I am responsible for the accuracy and
> originality of this work.

---

## Question 1 — How did AI tools support your documentation process, and where did they fall short?

The clearest benefit was speed on the parts of a README that are essentially
identical across every R project. Installation instructions, a repository tree,
a dependency list, a licence line — these follow conventions, the model knows
the conventions, and it produced all of them correctly on the first attempt.
Getting a complete scaffold in under a minute meant the hour I had went into
deciding what to say rather than into formatting.

It was also good at mechanics. Tables, fenced code blocks with the right
language tag, consistent heading levels, anchor links in the table of contents:
all correct, and all things I get wrong by hand.

Where it fell short was anything requiring knowledge of my project
specifically.

The most useful thing I noticed is that its failures split cleanly along one
line. Sections that are the same for every project came out finished. Sections
that depend on my data came out as `# TODO` placeholders or generic filler. And
the sections that matter most — why I estimate the baseline with a median rather
than a minimum, what happens to a night-shift household, why a missing reading
is not a zero — did not appear at all. The model cannot know those things and,
more importantly, it did not know that it did not know them. It never once said
"you need a section explaining your method here."

It also produced a claim I could not verify: that baseline load "typically
accounts for 20–30% of household consumption." That sits suspiciously close to
my own synthetic result of 24.3%, which is exactly why it was dangerous. Quoting
it would have implied my made-up data corroborates real-world research. I cut
it rather than soften it.

## Question 2 — How did you validate the AI-generated Markdown, and what did validation catch?

Three checks, and each caught a different class of problem.

**GitHub preview.** Two tables were missing the `|---|` separator row. The raw
Markdown looked completely fine — the pipes were all there — but the rendered
version showed them as run-on paragraphs. I would never have caught this by
proofreading the source, and it is the reason I now preview every Markdown file
before committing rather than trusting that valid-looking means valid.

**Knitting the `.Rmd`.** Knitting is stricter than previewing because it fails
loudly instead of degrading quietly. It caught a `#` inside a prose sentence
that R Markdown was interpreting as a heading, which broke the numbering of
every section after it.

**Reading real repositories.** I compared my draft against the `lubridate` and
`janitor` READMEs. This was the check that told me what to delete rather than
what to fix. Both of those state what the package does in the first line. My
generated draft opened with badges and a table of contents and did not say what
GridWatch was until the third screen. I moved the description and the headline
numbers to the top.

The general lesson is that "is the syntax valid", "does it render correctly" and
"is this actually a good README" are three separate questions. Only the first
can be answered by looking at the source, and only the third matters to a
reader.

## Question 3 — What are the ethical considerations in using AI for documentation, and how did you address them?

Attribution is the straightforward one. I have named the tool, listed every
prompt, and itemised what I changed, in this file and at the foot of the README.
Anyone can see the shape of the collaboration.

The serious consideration is accuracy, because documentation is trusted
differently from code. Code gets run; if it is wrong, something breaks. A README
gets believed. When I put the "20–30% of household consumption" line under my
own name, a reader has no way to distinguish the sentences I verified from the
ones I accepted because they sounded right. I would have converted a plausible
guess into an apparently sourced fact, and the reader would carry the cost of my
shortcut. That is why I treat verification as an obligation rather than a
polish step, and why I removed the claim outright instead of hedging it.

There is a third issue I find harder to resolve. A well-organised README has
always been a signal that someone cared enough to write one. AI makes that
signal cheap to fake, and a signal that is cheap to fake stops being
informative for everybody — including for people who did do the work. I do not
think the response is to write worse documentation deliberately. I think it is
that the conventional sections no longer carry much information, and the
sections that do are the ones a model cannot produce: the method, the
assumptions, the limits, the reasons behind a choice. Those are the sections I
wrote myself, and going forward they are the ones I would read first when
judging someone else's project.

---

## Note on this file

The assignment brief asks for responses to "all three Reflection Questions" but
does not print the questions in the instruction document. I have answered the
three implied by the stated learning objectives: how AI supported the process
and where it was weak, how I validated the output, and ethical practice
including attribution. If the LMS lists different wording I will realign these
answers accordingly.
