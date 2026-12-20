/**
 * 语义判定器：处理 JSON Schema 无法直接表达的跨字段不变量。
 * Schema 负责结构、类型、枚举、格式与正则；本判定器负责跨字段条件约束。
 */
export function evaluateRepoStandard(input) {
  const errors = [];

  if (input.docsSite && !input.homepage) {
    errors.push('REPO_HOMEPAGE_MISSING_FOR_DOCS');
  }

  if (input.docsSite && !input.workflows?.docsPages) {
    errors.push('REPO_DOCS_PUBLISH_WORKFLOW_MISSING');
  }

  if (input.visibility === 'public' && input.license === 'UNLICENSED') {
    errors.push('REPO_PUBLIC_LICENSE_REQUIRED');
  }

  const languages = input.readme?.languages ?? [];
  if (!languages.includes(input.readme?.primary)) {
    errors.push('REPO_README_PRIMARY_NOT_LISTED');
  }

  if (
    input.visibility === 'public' &&
    !(languages.includes('zh-CN') && languages.includes('en'))
  ) {
    errors.push('REPO_README_BILINGUAL_REQUIRED');
  }

  return { ok: errors.length === 0, errors };
}
