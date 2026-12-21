# Tuantuan

Software for people who haul produce from farms and wholesale markets into the city and sell it to a circle of regular customers.

## Language

**Hauler**:
A person or small team that makes trips to farms or wholesale markets and sells what they bring back to their own Customers.
_Avoid_: Merchant, seller, vendor, store

**Crew**:
The people who run a Hauler. A Crew member can also be a Customer of the same Hauler.
_Avoid_: Staff, admin, team members

**Owner**:
The one Crew member responsible for a Hauler, who decides who is on the Crew.
_Avoid_: Admin, manager

**Crew membership**:
One person's place on one Hauler's Crew, as the Owner or as Crew. A person can have Crew memberships with several Haulers.
_Avoid_: Staff record, role assignment

**Haul**:
A set of products a Hauler offers for ordering until a cutoff time, usually from one trip. A Hauler can have more than one Haul open at once.
_Avoid_: Run, drop, batch

**Cutoff**:
The time after which Customers can no longer place or change their Orders in a Haul. The Hauler can move it, even after it has passed. After the Cutoff, only the Crew can change Orders, and the Hauler buys to match them.
_Avoid_: Close time, deadline

**Product**:
Something a Hauler offers in a Haul, such as lychees. A Hauler can set a limit on how much can be ordered, but usually doesn't.
_Avoid_: Item, listing, SKU

**Size**:
One way a Product is sold, with its own fixed price, such as a full box for $45 or a half box for $25. All Sizes of a Product count towards the same limit.
_Avoid_: Variant, option

**Shortfall**:
When a Hauler ends up with less of a Product than was ordered, including none at all. The Hauler decides how much each affected Order gets.
_Avoid_: Stockout, backorder

**Payment**:
Money a Customer gave the Hauler for a Hand-off, recorded by the Crew. Tuantuan records Payments but never handles the money.
_Avoid_: Transaction, charge, checkout

**Customer**:
A person who orders from a particular Hauler.
_Avoid_: Client, buyer, member

**Customer membership**:
One person being a Customer of one Hauler: whether they are still a Customer or a Removed Customer, when they joined, and what the Hauler keeps for them, such as their delivery address and their own delivery fee. A person has at most one Customer membership with each Hauler.
_Avoid_: Subscription, account, follower

**New Customer**:
A Customer who hasn't yet received an Order at a Hand-off. Shown to the Crew so strangers stand out before the Hauler buys produce for them.
_Avoid_: Unverified, pending

**Join Link**:
A Hauler's unguessable link that makes whoever opens it and signs in a Customer straight away. The Hauler shares it only inside their existing community and can reset it at any time.
_Avoid_: Invite code, referral link

**Removed Customer**:
A person the Hauler has taken off their Customer list. They can't order, and a Join Link won't let them back in.
_Avoid_: Banned, blocked, deleted

**Visitor**:
Someone looking at a Hauler's page who is not yet one of their Customers. Each Hauler decides how much a Visitor sees: nothing, the products without prices, or the products with prices. A Visitor can never order.
_Avoid_: Guest, prospect, lead

**Order**:
One Customer's request for products from one Haul. A Customer has at most one Order per Haul.
_Avoid_: Cart, purchase

**Order line**:
One Size of a Product and how many of it an Order wants, at the price the Size had when it was ordered. Customers order whole numbers of a Size. The Crew can add a custom line with no Size, at an amount and price they choose.
_Avoid_: Item, line item, cart item

**Pickup**:
A time and place where a Hauler hands Orders to Customers, such as Saturday night at the usual spot. One Pickup can include Orders from several Hauls.
_Avoid_: Drop-off, meetup, distribution

**Pickup spot**:
A place a Hauler hands out Orders, saved with its address and notes, such as the usual spot. A Pickup is a Pickup spot at a time.
_Avoid_: Location, venue

**Delivery**:
A Hauler bringing a Customer's Orders to their address in one trip, for one delivery fee, instead of the Customer collecting them at a Pickup. One Delivery can include Orders from several Hauls.
_Avoid_: Drop-off, shipping

**Hand-off**:
One Customer receiving their Orders from a Hauler, either at a Pickup or by Delivery. A Pickup is made up of many Hand-offs. A Customer pays for a Hand-off as a whole: the Orders in it plus any delivery fee.
_Avoid_: Fulfillment, distribution
