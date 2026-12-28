# oberon-source

Reads Oberon-07z source, answers questions about it, and changes it safely. It is for programs such as a formatter, a check, an index of procedures, or a renaming in all files of a project. It keeps every byte and every comment, and it reads a text with mistakes too. It checks the grammar, not the types.

## Start

```sh
oberon new demo
cd demo
gritpack add @oberon/source 1.0.1
gritpack add @oberon/stdlib 1.0.0
```

The commands here use a Unix shell. Gritpack shows you the [Oberon](https://oberonlang.org) compiler licence and asks you to accept it.

Put this in `src/main.ob`. It prints the mistakes in a file, and its exported procedures with their comments:

```oberon
MODULE Main;
IMPORT Source, Process, Files := IO.Files, Console := IO.Console;

PROCEDURE Print(line: STRING);
BEGIN ASSERT(Console.PrintLine(line) = 0)
END Print;

PROCEDURE Show(file: Source.File);
VAR module, n: Source.Node; w: Source.Walker; m: Source.Mistake; i: INTEGER;
BEGIN
  FOR i := 0 TO Source.MistakeCount(file) - 1 DO
    Source.GetMistake(file, i, m); Print(Source.PlaceText(m.place) + ": " + Source.Explain(m))
  END;
  Source.Root(file, module); Source.Walk(module, w);
  WHILE Source.Step(w, n) DO
    IF (Source.Kind(n) = Source.Procedure) & Source.IsExported(n) THEN Print(Source.NameOf(n) + " " + Source.Doc(n)) END
  END
END Show;

PROCEDURE main(): INTEGER;
VAR path: STRING; text: BYTES; report: Files.Report; file: Source.File;
BEGIN
  IF Process.Argument(0, path) # Process.Ok THEN Print("Which file?")
  ELSIF Files.ReadAll(path, 100000000, text, report) # 0 THEN Print("cannot read " + path)
  ELSIF Source.Parse(text, file) <= Source.Syntax THEN Show(file) END
RETURN 0 END main;
END Main.
```

With this file it prints `4:18: expected :, found "INTEGER"` and `Add (** Nothing yet. *)`:

```
MODULE M;

(** Nothing yet. *)
PROCEDURE Add*(a INTEGER);
END Add;
END M.
```

`Parse` gives `Ok`, or `Syntax` if there are mistakes. The file is complete in both cases. With `TooLarge`, `TooDeep` or `NoSpace` it is as it was.

## The tree

`Parse` cuts the text into parts, and larger parts have smaller ones in them. Each part is a `Node`. This module

```
MODULE Hello;
VAR count: INTEGER;
END Hello.
```

has seven of them:

```
Module                 the whole text
    Path               Hello                    Naming
    Variables          VAR count: INTEGER;
        VariableList   count: INTEGER
            Definition count                    Naming
            Name       INTEGER                  TypeOf
    Path               Hello                    Closing
```

On the left is the kind of each node. On the right is its role: what it is for the node that it is in. A list of variables has a type, so `Child(n, Source.TypeOf, type)` finds that type, whatever kind it is.

- `Root(file, n)` is the module. `First(n, child)`, `Next(n)` and `Parent(n, up)` go from node to node, and give FALSE where there is none.
- `Walk(n, w)` and `Step(w, n)` give a node and everything in it, in the order of the text. `Skip(w)` leaves out what is in the last one.
- `Kind(n)` and `Role(n)` are numbers with names. `oberon doc` in your project prints all of them, and what each kind has in it. A later 1.x may add kinds, roles and mistakes, so give a `CASE` over them an `ELSE`.
- `NameOf(n)`, `Text(n)`, `IsExported(n)`, `IsVariable(n)` and `Operator(n)` tell what is written there.
- A `File` and a `Node` are plain values. Nothing needs closing, and a node keeps its file.

Three names of kinds come from the report of the language:

| Kind | What it is | Example |
|---|---|---|
| `Definition` | A name where it is declared, with its star. | `count` in `VAR count*: INTEGER` |
| `Designator` | A name with something behind it. | `list[3].size`, and `Files.Open(path)` too |
| `Qualified` | A name with its module, where only a type or a label can stand. Its two names are in it. | `Files.Report` in `VAR r: Files.Report` |

## Places

A place is a `Position` with a `line` and a `column`, both from 1. Columns are counted in characters, as the compiler does.

- `Place(file, byte, place)` gives the place of a byte. `PlaceText(place)` writes it as `4:18`. `Start(n)` and `Count(n)` are the bytes of a node.
- `NodeAtPlace(file, place, n)` gives the smallest node there. That is the name, if the place is at any letter of one.
- At a blank or a comment it is the node around it: the list, for a blank between two of its parts.
- It is FALSE in front of `MODULE`, behind the last point, at the end of the text, and for a place that the text does not have.
- `NodeAt(file, byte, n)` does the same for a byte, and `ByteAt(file, place)` gives the byte of a place, or -1.

## Comments

Each comment belongs to one node:

1. `After` a node that ends on the line where the comment starts.
2. `Above` a node, if there is no empty line between them.
3. `Inside` the smallest node around it otherwise.

`Doc(n)` is the comment with two stars that `oberon doc` shows for a declaration. `Owner(file, byte, n, where)` gives the node of a comment. `OpenComments(c, n, where)` and `NextComment(c, comment)` give the comments of a node. With `Every` for `where` they give all in it, those of smaller nodes too: `comment.owner` is the number of the node it belongs to, for `GetNode`, and `comment.where` is `Above`, `After` or `Inside`.

## Mistakes

`GetMistake(file, i, m)` gives a mistake with its place, and `Explain(m)` a sentence. `oberon` 1.2.0 finds the first mistake at the same place, mostly with the same words. Reading goes on behind a mistake. `IsBroken(n)` tells whether a node has a mistake in itself. Words that fit nowhere are in a node of kind `Error`.

What needs a declaration to decide is not a mistake here: `x` alone is a call, even if `x` is a variable.

`Parse` reads the language of Oberon 1.2. For 1.3, which has the tags `::hex` and `::base64`, set the version and use `ParseWithin`:

```oberon
Source.Defaults(limits); limits.version := Source.Version13;
status := Source.ParseWithin(text, limits, file);
```

`Newest` is the newest version that this library knows. A program with something from a later one can be read: what is new in it is a mistake, and the rest of the tree is there. `ParseWithin` stops the program if `limits.version` is no version it knows.

## Change

`Source.Edit` changes a file at its nodes. This puts a comment above each exported procedure that has none:

```oberon
MODULE Main;
IMPORT Source, Edit := Source.Edit, Text, Console := IO.Console;

PROCEDURE main(): INTEGER;
VAR file: Source.File; n: Source.Node; w: Source.Walker; e: Edit.Edits; result: STRING;
BEGIN
  ASSERT(Source.Parse(Text.Encode("MODULE M;\nPROCEDURE Add*;\nEND Add;\nEND M.\n"), file) = Source.Ok);
  Edit.Open(e, file); Source.Root(file, n); Source.Walk(n, w);
  WHILE Source.Step(w, n) DO
    IF (Source.Kind(n) = Source.Procedure) & Source.IsExported(n) & (Source.Doc(n) = "") THEN Edit.Before(e, n, "(** To do. *)\n") END
  END;
  IF Edit.Apply(e, file) = Edit.Ok THEN Source.Root(file, n); result := Source.Text(n) ELSE result := Edit.Reason(e) END;
  ASSERT(Console.PrintLine(result) = 0)
RETURN 0 END main;
END Main.
```

- `Replace(e, n, text)` puts a text in the place of a node. `Before(e, n, text)` and `After(e, n, text)` put one beside it. Blanks and separators belong to the text.
- `Remove(e, n)` takes a node away with its separator, its own comments, and its line if nothing else is there. Its comment has the rules for each kind of list.
- `Apply(e, file)` makes the new text and reads it. `Ok` promises that every byte outside the edits is the same, and that it is read as before. With another result `file` is as it was. `Problem(e, n)` gives the node it was about, and `Reason(e)` tells why.

| Result | Why |
|---|---|
| `Overlap` | Two edits touch the same bytes, or one is inside a node that another replaces or removes. |
| `OtherFile` | A node is of another file, or of this one before the last `Apply`. |
| `NewMistake` | The new text has a mistake that was not there. |
| `ChangesAround` | It has none, but something outside the edits would mean something else. |
| `TooLarge`, `TooDeep`, `NoSpace` | As for `Parse`, with the limits the file was read with. |

For example, `b + c` in the place of `a` in `a * 2` is `ChangesAround`, because it would be read as `b + (c * 2)`. `(b + c)` is `Ok`.

`Apply` knows the grammar and not what names mean. A name that is removed may still be used elsewhere. To rename, use `Source.Names`. A comment that is kept can belong to another node afterwards.

## Names

`Source.Names` tells what each name in some files means, finds the uses of a declaration, and gives it another name. Here the name at line 1, column 15 of the first file becomes `Count` in both:

```oberon
MODULE Main;
IMPORT Source, Names := Source.Names, Text, Console := IO.Console;

VAR names: Names.Names;

PROCEDURE Add(path, text: STRING);
VAR file: Source.File;
BEGIN ASSERT((Source.Parse(Text.Encode(text), file) = Source.Ok) & (Names.Add(names, file, path) = Names.Ok))
END Add;

PROCEDURE main(): INTEGER;
VAR file: Source.File; n: Source.Node; place: Source.Position; i: INTEGER;
BEGIN
  Names.Open(names); Add("src/A.ob", "MODULE A; VAR x*: INTEGER; END A."); Add("src/B.ob", "MODULE B; IMPORT A; BEGIN A.x := 1 END B.");
  ASSERT(Names.Resolve(names) = Names.Ok); Names.GetFile(names, 0, file); place.line := 1; place.column := 15;
  IF Source.NodeAtPlace(file, place, n) & (Names.RenameExported(names, n, "Count") = Names.Ok) THEN
    FOR i := 0 TO Names.FileCount(names) - 1 DO
      Names.GetFile(names, i, file); Source.Root(file, n); ASSERT(Console.PrintLine(Names.PathOf(names, i) + ": " + Source.Text(n)) = 0)
    END
  ELSE ASSERT(Console.PrintLine(Names.Reason(names)) = 0) END;
  Names.Close(names)
RETURN 0 END main;
END Main.
```

- `Add(names, file, path)` gives the files numbers from 0. `GetFile` and `PathOf` give a file and its path by the number, and `PlaceOf(names, n)` is a node's place with its path, such as `src/B.ob:1:29`. The path is only kept, never read. A text or a path that is there already is `AddedTwice`.
- `Meaning(names, n)` is `Declared`, `BuiltIn`, `Unread`, `Missing`, `Ambiguous` or `Nothing`. `Declaration(names, n, file, declaration)` gives the node where it is declared, in any of the files.
- Names knows only the files that were added. A name from another module is `Unread`, and `Needs(names, n)` is the module that would tell more. Add all parts of a module: names of a part that is left out are `Missing`.
- Take one `Names` for each program. Files with the same module name are parts of one module: with two `MODULE Main` together, what both declare is `Ambiguous`.
- `FindUses(names, declaration, uses)` and `NextUse(names, uses, file, use)` give the uses, file by file.
- `Rename(names, declaration, name)` changes the declaration and all its uses. With `Ok` every name in the files means the same declaration as before. It is refused if one would not, and `Problem` and `Reason` tell where and why. `CheckName` only asks.
- `Rename` refuses what is exported. `RenameExported` does it: then all modules that use it must be among the files.
- After a renaming the nodes of the files that changed, and all `Uses`, are out of date. Calls answer them with `OtherFile`.

| Result | Why |
|---|---|
| `NotAName` | The new name is no name, or a word such as `END`. |
| `Taken` | The same place has a declaration with that name. |
| `Hidden` | Some name would mean another declaration than now. |
| `Exported` | It is free here, but modules that were not added may use the declaration. |
| `NotSure` | The declaration is not in these files or is there twice, or a record it extends is in a module that was not added. |
| `Fixed` | A module, a name of the language, or `Main.main`. |
| `HasMistakes` | A file does not follow the grammar. |

`Rename` adds to the text in two places:

| Before | After |
|---|---|
| `IMPORT IO.Files;` | `IMPORT Disk := IO.Files;` |
| `EXTERN "C" PROCEDURE getpid(): INTEGER;` | `EXTERN "C" PROCEDURE ProcessId(): INTEGER ["getpid"];` |

For the first, rename `Files` at any use of it, such as the one in `Files.Open(path)`. The path in the import is the name of the module, which is `Fixed`.

Comments, strings and hints keep the old name. `FindMentions(names, "Old", mentions)` and `NextMention(names, mentions, mention)` give their files and places, so that a program can say "3 comments still say Old".

It looks at types only as far as fields need them. It does not check them.

## Tokens

A token is the smallest piece of a text: a word, a number, a sign such as `:=`, a blank or a comment. `Source.Tokens` gives them alone, without the tree and without a heap: `Open(s, text)`, then `Next(s, t)` until it is FALSE. All tokens together are the text, byte for byte, whatever the text is.

## Examples

- `examples/exports` prints the exported procedures of a file with their comments.
- `examples/lengths` prints every number that stands in the length of an array, with its place.
- `examples/unused` prints declarations and imports that nothing uses: `unused FILE ...`.
- `examples/where` prints where a name is declared, with its comment: `where LINE:COLUMN FILE ...`.
- `examples/argument` gives every call of a procedure an argument more: `argument PROCEDURE TEXT FILE`.
- `examples/rename` gives a declaration another name in all files of a program: `rename LINE:COLUMN NAME FILE ...`.

## Cost

It reads two to three MB in a second, and keeps four to five bytes for each byte of the text. `Apply` takes three to five times as long as `Parse`. `Resolve` takes about four times as long as `Parse`, and a renaming reads and resolves all files again. The time grows with the size of the text. See [LIMITS.md](LIMITS.md) for what is limited. It needs a heap.

## Running the tests

```sh
git clone https://github.com/frogfishio/oberon-source.git
cd oberon-source
gritpack sync
oberon run --member tests/tokens
oberon run --member tests/tree
oberon run --member tests/edit
oberon run --member tests/names
```

The tests run on Linux x86-64 with Oberon 1.2.0 and 1.3.1, and on macOS arm64 with 1.2.0. Exit status 0 means that every test passed. A failure names the line that failed. For the example programs, build one and let the script compare what it does:

```sh
oberon build --member examples/rename -o rename
sh tests/example.sh rename "$PWD/rename" .
```

What the tests do:

- `tests/tokens` and `tests/tree` have small texts with the tokens, trees, comments and mistakes that they give. They cut texts at every place and change them at random.
- `tests/tree` looks that no two groups of public numbers, such as kinds and roles, share one. It also compares with the compiler: `judge PROGRAM FOLDER SEED COUNT` changes a module that has the whole grammar in it, writes it into a folder with a `gritpack.toml`, and runs `PROGRAM check`. `judge13` does the same for a compiler of version 1.3, with random `::hex` and `::base64` literals too. It prints each case with another first mistake, for a person to look at.
- `tests/edit` has small texts with edits and what they must give. Then it makes edits at random, and compares with a second and simpler way to say what must come out. `random SEED COUNT FOLDER FILE ...` does the same with other files, and writes the results for a compiler to read.
- `tests/names` has small files with what each name in them means, and with renamings and what they must give. `random SEED COUNT FOLDER FILE ...` renames declarations at random in a whole program, and writes the files for a compiler. The tests of our other libraries were renamed like that, compiled, and compared in what they print.
- `tests/files` reads every `.ob` file below the folders given to it: `oberon run --member tests/files -- FOLDER ...`. `symbols JSON FILE ...` compares the exports of these files, as `Source.Names` finds them, with JSON, what `oberon inspect --symbols --json` says: the name, the place, the declaration and the comment. It also looks whether each name used from another module is exported there.

## Licence

MIT, see [LICENSE](LICENSE).
