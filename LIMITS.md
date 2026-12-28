# Limits

`Parse` reads any text of up to 4 GB, as deep as it goes. Nothing else has an end but the memory:

- Your own limits: `ParseWithin` takes `bytes`, `depth` and `version`. `Defaults` fills in the ones of `Parse`, and 0 means that nothing is
  allowed. Beyond them the result is `TooLarge` or `TooDeep`, and the file is as it was. Set them for texts of strangers, to say how much
  memory one of them may cost.
- The depth of a text costs memory, not the stack, so that no text can end the program. One call of `NodeAt`, `Owner` or `Parent` up to the
  top goes through all levels around a place: a program that asks for each byte of a very deep text should set `depth`, or go through the
  tree with `Walk` and `Every`.
- `version` is `Version12` or `Version13`, because only these two are tested against a compiler. With another number `ParseWithin` ends the
  program. A text with something newer can be read, and what is new in it is a mistake.
- Edits, files and names: any number. The tables of `Source.Names` need about 30 bytes for each byte of text. A renaming has them twice for a
  moment, the old ones and the new ones, because it compares them.
- Without memory the result is `NoSpace`, and files, edits and meanings are as they were.

The numbers below stand in the source. Only the first one is a limit of a text.

## places-of-four-bytes
- Value: 4294967295
- Why: each token and each node keeps its places in fields of four bytes. With eight the tables of every file would be twice the size: now
  they have four to five bytes for each byte of text.
- At the limit: a text with more bytes is `TooLarge`, and the file is as it was.

## any-depth
- Value: 9223372036854775807
- Why: `Defaults` allows any depth. This is the largest `INTEGER`, so no text reaches it.
- At the limit: nothing happens. The memory ends first, with `NoSpace`.

## fields-in-tables
- Value: 21, 4
- Why: an edit is a row of one byte for its kind, four for the node, and eight each for the start and the size of its text. A place has four
  bytes.
- At the limit: nothing happens. A table has any number of rows.

## blocks
- Value: 4096, 256, 64, 32
- Why: tables and texts are gathered in blocks of 4096 bytes, long numbers and names in smaller ones, open things in blocks of 256, and names
  are found through pages of 32. One byte at a time would copy a text for each byte.
- At the limit: the next block begins.

## numbers-of-the-language
- Value: 9223372036854775807, 1114111, 16777215, 65, 16, 10, 6
- Why: the largest `INTEGER` and the last character of Unicode. Numbers have the base 16 or 10, and 65 is the letter A,
  the first digit behind 9. In `\u{...}` there are one to six digits, so 16777215 at most.
- At the limit: a larger number in a text is a mistake with the code `IntegerRange`, `BadScalar` or `BadEscape`, as the
  compiler has it.

## digits-that-fit
- Value: 200, 3
- Why: a `REAL` with up to 200 digits before the point, and an exponent of up to two digits behind its `E`, is below 1E300 and always fits.
  Only the others are calculated, because that takes longer.
- At the limit: the number is calculated, and one above the largest `REAL` is a mistake with the code `RealRange`.

## longest-word
- Value: 9
- Why: `PROCEDURE` is the longest word of the language and has nine letters. A longer name can be none of them.
- At the limit: the name is a name. It may have any length.

## bytes-of-a-character
- Value: 128, 4, 3, 2
- Why: UTF-8 has one byte for characters below 128, and two to four for the others. The byte order mark has three.
- At the limit: a byte that does not fit is a mistake with the code `BadCharacter`.

## small-steps
- Value: 3, 2
- Why: these count what the grammar has: `CONST`, `TYPE` and `VAR` come first, second and third, a tag begins with two colons, a group of
  base64 has at most two signs `=`, and two line breaks make an empty line. Where a rule or the order of edits has steps, they are numbered.
- At the limit: a section out of order or a third `=` is a mistake. More line breaks are still an empty line.
