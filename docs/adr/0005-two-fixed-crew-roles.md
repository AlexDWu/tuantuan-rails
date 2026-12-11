---
status: accepted
---

# Two fixed Crew roles, not configurable access control

A Hauler is usually one to three family members, so access is two fixed roles rather than role-based access control with configurable permissions. Every Crew member can run Hauls, edit Orders, approve Customers and handle Hand-offs. Only the Owner can also add or remove Crew members and delete the Hauler. Each Hauler has exactly one Owner. All permission checks live in one policy layer, so a third fixed role can be added in one place if a real Hauler needs it. We'll only move to configurable roles if that keeps happening.

## Considered Options

- **All Crew equal**: simplest, but no one is clearly responsible when a Crew member leaves or loses their phone.
- **Configurable roles and permissions**: flexible, but heavy to build, and every Hauler would have to set up permissions before taking an Order.
