// This order follows a reader, not the order in which the measurements were made.
export const questions = [
  {
    id:'four', chapter:'The first prime', where:'§1.5', image:'four/comparison.svg',
    title:'How do I get to the start?',
    ask:'I can give you six primes, each within two units of the next. Together they get us across the ring from 46 to 58. I’ll even give you as much time as you like. Can you get to the first one from zero?',
    try:'Choose 46 → 58. Change just the starting rule. Then try changing the outside radius of the first ring from 47 to 48.',
    answer:'From zero I get stuck at (17, 42), short of radius 46. If you let me begin on (19, 44), I can get across in five jumps. The narrower question about a particular ring becomes rather useful when even a free start doesn’t help.',
    alt:'The first ring has a crossing from the origin. One unit farther out it has no crossing. The third ring can be crossed from an unreachable start.'
  },
  {
    id:'errors',chapter:'One mistake',where:'§1.5',image:'errors/comparison.svg',
    title:'Can one bad dot get us across?',
    ask:'Pick one of the two rings. I’m going to make one very small change to the program. You can insist that the impala starts and finishes on genuine primes.',
    try:'Delete a jump in the smaller ring. Put it back. Add a dot in the larger ring.',
    answer:'The jump we lost was the only way to reach a finish in the smaller ring. On the larger one we invented a landing at (19, 42). Go two more units up and we can finish on (19, 44), a perfectly good prime. Checking the ends of a walk isn’t going to be enough.',
    alt:'One missing edge blocks a true crossing. One composite landing creates a false one.'
  },
  {
    id:'letters',chapter:'Two farmers',where:'§§3.2.5, 3.4.2',image:'../figures/letters.svg',
    title:'Which of the numbers have to agree?',
    ask:'Cut a square out of a piece of graph paper. Give the farmer next door a square of his own. Give each of them a little extra land on the other side of the fence. Let them work independently. I’d like the answer in the post.',
    try:'Allow the detour. Look at byte 212 in each letter. Then try the sweep, go to column four and switch rings.',
    answer:'The farmers agree on which port comes first, which second and which third. Their private names for the groups can be completely different. In column four the two runs have identical lists and marks. One got across in column three. The other never will. I have to keep one more bit.',
    alt:'The right farmer uses two primes the left one cannot see. He gives the same number to ports one and two.'
  },
  {
    id:'ports',dir:'release/ports',chapter:'Six bytes',where:'§3.4.1',image:'release/ports/comparison.svg',
    title:'Please stop sending me the same number',
    ask:'I have two lists with 22 entries apiece. Six entries on each list are repetitions. If we strike out the repetitions we still have two lists of exactly the same length. What could possibly go wrong?',
    try:'Drop the repeats. See who is in fifth place on each list.',
    answer:'On one farm the fifth entry used to be the sixth. On the other it was always fifth. I just built a road between two groups of 63 and 21 primes. I also lost a real road. I needed the repetition to tell me that two different gates went to the same place.',
    alt:'The fifth entries cease to refer to the same port when the two farms delete repeated labels.'
  },
  {
    id:'bridge',dir:'witness-table',chapter:'A false prime',where:'Appendix C.2',image:'../figures/false-bridge.svg',
    title:'What if both programs agree?',
    ask:'At a radius of about 855 million, here are two lonely primes and a very obliging dot between them. It has survived division by all our small primes. It has passed another test using powers of two.',
    try:'Try the second witness. Ask what became of the road through the middle.',
    answer:'The norm of the middle dot is 9,046,733 × 80,823,503,689. If both of my programs stop at the first test they can agree down to the last jump. Both will be wrong.',
    alt:'A composite dot passes one strong probable-prime test and fails the next. The two outer points become isolated.'
  },
  {
    id:'seam',chapter:'Starting again',where:'§7.3',image:'../figures/seam.svg',
    title:'Why keep primes I can’t get to?',
    ask:'At radius 16 there are four primes worth remembering in this eighth of the plane. I can get to precisely one of them. The prime I’d like to get to next is just outside the circle.',
    try:'Raise the maximum distance squared from 372 to 373. Try throwing away the three primes. What if I give you all four for free?',
    answer:'To get to a prime at distance √257 I have to go out to √373 and come back. I need the connection between two old primes I hadn’t reached at 16. Give me all four prime starts and I get there too early. Let me keep only the one I got to and I never get there.',
    alt:'The route to Q goes out to (7, 18) and uses a connection in the old disk on the way back.'
  },
  {
    id:'turn',chapter:'Seventeen',where:'§6.13',image:'../figures/turn.svg',
    title:'Both primes are on my farm',
    ask:'Take the last prime John Tinsman reports for jumps of length √34. Put an impala straight on it. Pick a second prime on the very same farm. How much land do I have to borrow from the farmer on the left to get there?',
    try:'Give me sixteen units. Give me one more. I’ll also take an eighteenth if you’re offering.',
    answer:'Even if you let me take as many jumps as I like, sixteen units won’t do. With seventeen I have 480 ways of getting there in 43 jumps. An eighteenth gives me another 240. Fortunately I can ask the farmer on the left for his report.',
    alt:'Every route has seven consecutive landings beyond the margin. At least one landing must lie seventeen units past the fence.'
  },
  {
    id:'exit',chapter:'The one jump',where:'§6.10',image:'../figures/last-four.svg',
    title:'Guess one of my 162,855 jumps',
    ask:'I’ll give you only the very last prime and the fact that I came from far away. Where did I have to jump? Here K is the square of the longest jump I am allowed.',
    try:'Change K from 39 to 40 and see what opens up. Now change it to 50.',
    answer:'At 39 we have a complete component of four primes. At 40 there is just one way into it from outside, from P to A. At 50 a second entrance opens up. There is no need to trust my recollection of the walk. We can check every possible neighbour of the four primes.',
    alt:'The four last primes have one possible entrance at squared jump 40. A second opens at 50.'
  },
  {
    id:'finish',chapter:'Half a unit',where:'§§6.11–6.12',image:'../figures/last-metre.svg',
    title:'What if I never go to the last prime?',
    ask:'You have just found a jump I absolutely have to make to get to T. I’d like to cross the ring without making it. Shall we have a look at the other two finishes?',
    try:'Forbid the jump. Start at +0. Now let the outside circle grow by half a unit.',
    answer:'The three possible finishes in this drawing lie on a straight line. I can use any of the three at the integer width 184,847. Half a unit farther out, only T is left of these three. Proving that there isn’t some other finish on the far side of the ring is a much bigger calculation.',
    alt:'Two forks lead to U and V without passing through the compulsory entrance to T. The three finishes have different exact limits.'
  }
];
