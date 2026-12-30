import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';
import starlightLlmsTxt from 'starlight-llms-txt';
import { readdir, rename, rm } from 'node:fs/promises';

const repo = 'https://github.com/J-T-McC/dev-team';

// One sitemap.xml listing every page: these docs never need sitemap-index.xml and its parts.
const flatSitemap = {
  name: 'flat-sitemap',
  hooks: {
    'astro:build:done': async ({ dir }) => {
      const parts = (await readdir(dir)).filter((f) => /^sitemap-\d+\.xml$/.test(f));
      if (parts.length !== 1) throw new Error(`flat-sitemap: expected one sitemap part, found ${parts.length}`);
      await rename(new URL(parts[0], dir), new URL('sitemap.xml', dir));
      await rm(new URL('sitemap-index.xml', dir));
    },
  },
};

export default defineConfig({
  site: 'https://j-t-mcc.github.io',
  base: '/dev-team',
  // The screenshots and the workflow diagram live in examples/, outside the site folder.
  vite: { server: { fs: { allow: ['..'] } } },
  integrations: [
    starlight({
      title: 'dev-team',
      logo: { src: './src/assets/icon.svg' },
      favicon: '/favicon-32x32.png',
      description:
        'A multi-agent Claude Code plugin that runs feature work like a small software team, in your own conversation or as parallel sessions on Orca.',
      social: [{ icon: 'github', label: 'GitHub', href: repo }],
      // Google Search Console ownership check.
      head: [
        {
          tag: 'meta',
          attrs: { name: 'google-site-verification', content: 'nqshZ9Z4f7QQO4C063Afx5z5lAFUKARzlbqOVNDjBEg' },
        },
        { tag: 'link', attrs: { rel: 'apple-touch-icon', href: '/dev-team/apple-touch-icon.png' } },
        // Replaces Starlight's link to sitemap-index.xml (flatSitemap below).
        { tag: 'link', attrs: { rel: 'sitemap', href: '/dev-team/sitemap.xml' } },
      ],
      editLink: { baseUrl: `${repo}/edit/main/site/` },
      customCss: ['./src/styles/custom.css'],
      // llms.txt, llms-full.txt and llms-small.txt for agents, built from these pages.
      plugins: [
        starlightLlmsTxt({
          details: [
            'Install with `/plugin marketplace add J-T-McC/dev-team`, then `/plugin install dev-team@dev-team` and pick local scope (this project only; from a shell: `claude plugin install dev-team@dev-team --scope local`), and set up a project by asking Claude to set up dev-team (the `dev-team:bootstrap` skill).',
            "It runs two ways. By default every role runs inline in the user's own Claude Code conversation, one at a time, and a subagent starts only for parallel streams of work, an independent review, or a phase too big for the conversation: the low-token mode. Under the optional Orca runtime every role runs as its own top-level Claude Code session, never a subagent, several at once, and the user's session coordinates them; every task starts a fresh session, so it costs more.",
            "The roles write their documents (briefs or PRDs, designs, plans, ADRs, task files, reviews) into a workspace folder in the project's repo. The plugin brings no stack or tools of its own: every session runs on the project's CLAUDE.md, skills, plugins and MCP servers.",
          ].join('\n\n'),
          optionalLinks: [
            {
              label: 'README',
              url: 'https://raw.githubusercontent.com/J-T-McC/dev-team/main/README.md',
              description: 'the whole plugin on one page',
            },
            {
              label: 'Workflow rules',
              url: `${repo}/tree/main/workflow`,
              description: 'the rules the roles follow, one file per subject',
            },
          ],
        }),
      ],
      sidebar: [
        { label: 'Start here', items: ['agentic-workflow', 'getting-started', 'updating'] },
        {
          label: 'How it works',
          items: ['pipeline', 'roles', 'trying-it', 'autonomy', 'workspace', 'team-rules', 'costs'],
        },
        {
          label: 'Owner board',
          items: ['board', 'board/focus', 'board/dashboard', 'board/testing', 'board/allowed', 'board/phone'],
        },
        { label: 'Optional', items: ['orca', 'orca-recommended', 'tickets', 'checkins'] },
        { label: 'Reference', items: ['reference/settings', 'reference/commands'] },
      ],
    }),
    flatSitemap,
  ],
});
