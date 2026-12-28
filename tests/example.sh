#!/bin/sh
# example.sh exports|lengths|rename|where|unused|argument PROGRAM FOLDER: run an example on one small module and compare every line it prints.
set -eu
which=$1; exe=$2
work=$(mktemp -d "$3/source-example.XXXXXXXX")
work=$(cd "$work" && pwd)
trap 'rm -rf -- "$work"' EXIT HUP INT TERM
cd "$work"
# With a heap report among its lines, nothing may be left in the heap.
freed() { if grep -q 'live_records=' err; then grep -qF 'live_records=0' err; fi; }
cat >Shop.ob <<'END'
MODULE Shop;
CONST Most = 8;
TYPE Name* = ARRAY 40 OF CHAR; Grid = ARRAY Most, 2 * 3 OF INTEGER;
VAR open: ARRAY Most OF BOOLEAN;

(** Opens the shop. *)
PROCEDURE Open*;
END Open;

PROCEDURE Hidden;
END Hidden;

PROCEDURE Price*(name: Name): INTEGER;
RETURN 7 END Price;

END Shop.
END
case $which in
  exports) cat >wanted <<'END'
MODULE Shop

(** Opens the shop. *)
Open

Price(name: Name): INTEGER
END
  ;;
  lengths) cat >wanted <<'END'
Shop.ob:3:20: 40 in ARRAY 40 OF CHAR
Shop.ob:3:51: 2 in ARRAY Most, 2 * 3 OF INTEGER
Shop.ob:3:55: 3 in ARRAY Most, 2 * 3 OF INTEGER
END
  ;;
  rename)
    cat >Client.ob <<'END'
MODULE Client; IMPORT Shop; VAR n: Shop.Name; i: INTEGER;
BEGIN (* Price *) i := Shop.Price(n) END Client.
END
    if "$exe" 13:11 Name Shop.ob Client.ob >found 2>err; then echo "a name that is taken must be refused"; exit 1; fi
    grep -F 'Shop.ob:3:6: there is another Name in the same place' found; grep -F 'BEGIN (* Price *) i := Shop.Price(n)' Client.ob
    if "$exe" 99:1 Name Shop.ob >found 2>err; then echo "a place without a name must fail"; exit 1; fi
    grep -F 'there is no name at this place' found
    cat >wanted <<'END'
changed Shop.ob
changed Client.ob
Client.ob:2:10: this still says Price
END
    "$exe" 13:11 Cost Shop.ob Client.ob >found 2>err || { cat found err; exit 1; }
    cat err; diff wanted found; freed
    if "$exe" 13 Cost Shop.ob >found 2>err; then echo "a place without a column must fail"; exit 1; fi
    grep -F 'usage: rename LINE:COLUMN NAME FILE ...' found
    if "$exe" 13:11 Price Shop.ob missing.ob >found 2>err; then echo "a missing file must fail"; exit 1; fi
    grep -F 'cannot read missing.ob' found
    grep -F 'BEGIN (* Price *) i := Shop.Cost(n) END Client.' Client.ob; grep -F 'PROCEDURE Cost*(name: Name): INTEGER;' Shop.ob; grep -F 'RETURN 7 END Cost;' Shop.ob
    exit 0
  ;;
  where)
    cat >Client.ob <<'END'
MODULE Client; IMPORT Shop, Other; VAR n: Shop.Name;
BEGIN Shop.Open; Other.Go; n[0] := CHR(LEN(n) + no) END Client.
END
    # Any letter of a name will do. A blank is no name.
    for at in 2:12 2:15; do "$exe" $at Client.ob Shop.ob >found 2>err; cat err; grep -xF 'Shop.ob:7:11: Open (** Opens the shop. *)' found; freed; done
    "$exe" 2:28 Client.ob Shop.ob >found 2>err; cat err; grep -F 'Client.ob:1:40: n' found; freed
    "$exe" 2:40 Client.ob Shop.ob >found 2>err; cat err; grep -xF 'LEN belongs to the language' found; freed
    if "$exe" 2:24 Client.ob Shop.ob >found 2>err; then echo "a name that is not there must fail"; exit 1; fi
    grep -xF 'Go is in Other, which is not among the files' found
    if "$exe" 2:49 Client.ob Shop.ob >found 2>err; then echo "a name without a declaration must fail"; exit 1; fi
    grep -F 'no is not declared in these files' found
    if "$exe" 2:6 Client.ob Shop.ob >found 2>err; then echo "a place without a name must fail"; exit 1; fi
    grep -xF 'there is no name at this place' found
    if "$exe" 2:12 Client.ob missing.ob >found 2>err; then echo "a missing file must fail"; exit 1; fi
    grep -F 'cannot read missing.ob' found
    exit 0
  ;;
  unused) cat >wanted <<'END'
Shop.ob:3:32: Grid is not used
Shop.ob:4:5: open is not used
Shop.ob:10:11: Hidden is not used
Shop.ob:13:18: name is not used
END
  ;;
  argument)
    cat >Client.ob <<'END'
MODULE Client; IMPORT Log;
BEGIN Log.Say(1); Log.Say; Log.Say(); Log.Say(Log.Say(2), 3 (* three *)); Log.Says(4); Say(5); Log.Close END Client.
END
    cat >wanted <<'END'
MODULE Client; IMPORT Log;
BEGIN Log.Say(1, TRUE); Log.Say(TRUE); Log.Say(TRUE); Log.Say(Log.Say(2, TRUE), 3, TRUE (* three *)); Log.Says(4); Say(5); Log.Close END Client.
END
    "$exe" Log.Say TRUE Client.ob >found 2>err || { cat found err; exit 1; }
    cat err; diff wanted Client.ob; freed
    if "$exe" Log.Say '1, (' Client.ob >found 2>err; then echo "a text with a mistake must fail"; exit 1; fi
    cat found; diff wanted Client.ob
    if "$exe" Log.Say TRUE missing.ob >found 2>err; then echo "a missing file must fail"; exit 1; fi
    grep -F 'cannot read missing.ob' found
    exit 0
  ;;
esac

"$exe" Shop.ob >found 2>err || { cat found err; exit 1; }
cat err; diff wanted found; freed
if "$exe" missing.ob >found 2>err; then echo "a missing file must fail"; exit 1; fi
grep -F 'cannot read missing.ob' found
