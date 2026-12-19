# Recipe images live in a public bucket

The `toki-images` bucket stays public: anyone with an image URL can read it, and only members of the owning household can write or delete under that household's path. Recipe photos are not sensitive, and public URLs cache cleanly and never expire.

## Considered Options

- **Private bucket with signed URLs**: hides images from link holders, but every render needs a fresh signed URL and cached URLs expire.

## Consequences

- Production has the bucket public, but the declarative schema still creates it private and lets any signed-in user write anywhere. BOO-73 aligns the schema and scopes writes to the household path.
