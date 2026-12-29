# VSC-577 closure: the live AI Engineer CV shows the longer title

| Field | Value |
|---|---|
| Revision | 1 |
| Date | 2026-12-29 |
| Item | VSC-577, Roadmap item VSC-436 |
| Merged | site pull request 39, merge commit `958a87618018`, 2026-12-29T17:36:12Z; `pages.yml` run on it: success |

The criterion is: pdftotext of the live PDF shows the longer title. Read on 2026-12-29 at 18:03:55 UTC:

    $ curl -sL -o live.pdf https://milosvasic.ru/downloads/Milos_Vasic_CV_AI_Engineer_EN.pdf      (200, 341536 bytes)
    $ sha256sum live.pdf
    caba75ade45f715ff8262e368045b7d980607bb568ec5f2e2428791ba7d2a3a2  live.pdf
    $ pdftotext -layout live.pdf - | grep -A1 youngculture
    Senior Software Engineer, mobile team, youngculture AG · Belgrade, Serbia (for youngculture AG,
    Zurich) · 03/2013 - 07/2014
    $ pdftotext -layout live.pdf - | grep -c 'Senior Software Engineer, youngculture AG'
    0

The title is "Senior Software Engineer, mobile team"; the employer is printed after it. Without `-layout` the two lines
are the same. The old text, counted by the last command, is gone.

The file on site main has the same checksum. The copy in this repository, `assets/milosvasic.ru/static/cv/`, is still
the file of 2.1.6 (`15f72110a5d7`); replacing it is part of VSC-595.
