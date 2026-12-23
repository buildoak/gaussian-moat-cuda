# Distinguishing the eleven states of two contacts

Try [the two drawings](index.html) after §E.5. Save the HTML file and open it locally. Everything it needs is in the file.

There are two contacts, x and y, and a vertex for each collar, s and t. One drawing remembers a connection between x and y. In the other it has gone missing. Can we give both collectors the same new joins and get different answers?

Then try **Two inner marks**. We lose precisely the same connection. This time both contacts already have an inner mark.

## Check it on paper

A graph on the four named vertices has six possible undirected edges. Use each of the 64 graphs as the old graph and each as the continuation. For each pair take the union and ask whether s and t are connected. Give each old graph a row of 64 answers.

* Once the terminals are connected, all the entries in the row are yes.
* Otherwise a contact can belong to either terminal class or to neither. For two contacts this gives nine possibilities. In one of those nine both contacts are unmarked. They might still belong to the same class. That makes ten possibilities, plus the row of yeses.

Eleven distinct rows need four bits if every message has the same length. We have allowed arbitrary undirected graphs at the cut. The Gaussian prime graph can restrict which messages we ever need.

## Check it by program

From this directory, run

```sh
python3 -B check.py
node build.mjs --check
node test.mjs
```

[Python](check.py) uses breadth-first search. [JavaScript](model.js) joins equivalence classes. Both approaches try all 4,096 pairs. The [page builder](build.mjs) also checks that the six tests printed under the drawings distinguish all eleven rows. Run it without the flag to regenerate the page. The [test](test.mjs) exercises the controls without a browser.

In [Interface.lean](../../../formal/TileOp/Interface.lean) the two old graphs can have different interiors. The theorem `observations` gives the condition for equality of all their answers. [TwoContacts.lean](../../../formal/TileOp/TwoContacts.lean) checks the eleven states and the minimum number of bits. Use the [Lean instructions](../../../formal/) to replay the proofs.

[What if we have more than two contacts?](../messages/) Try sixteen on the common strip of §3.2.3. The [general proof](../../../formal/TileOp/Messages.lean) counts the answers for any number of contacts named in advance.
