//! Hand-written primitives that the code generator relies on.
//!
//! The generator emits strongly typed Rust counterparts for all TypeScript
//! interfaces and enums into `state.rs`, `actions.rs`, `commands.rs`,
//! `notifications.rs`, and `messages.rs`. This file contains the small set of
//! bespoke shapes the generator cannot express as a plain struct.

use serde::{Deserialize, Serialize};

/// A URI string, e.g. `ahp-root://` or `ahp-session:/<uuid>`.
pub type Uri = String;

/// Well-known channel URI for the root channel.
///
/// Subscribe to this URI to receive [`crate::state::RootState`] snapshots
/// and root-level actions (agents changed, active sessions changed,
/// terminals changed, config changed). Always present on every host.
pub const ROOT_RESOURCE_URI: &str = "ahp-root://";

/// A string that may optionally be rendered as Markdown.
///
/// Serialized as either a plain JSON string or `{ "markdown": "..." }`.
#[derive(Debug, Clone, PartialEq, Serialize, Deserialize)]
#[serde(untagged)]
pub enum StringOrMarkdown {
    /// Plain text rendered verbatim.
    Plain(String),
    /// Markdown-rendered object `{ "markdown": "..." }`.
    Markdown {
        /// Markdown source.
        markdown: String,
    },
}

impl Default for StringOrMarkdown {
    fn default() -> Self {
        Self::Plain(String::new())
    }
}

impl StringOrMarkdown {
    /// Returns the raw text regardless of kind.
    pub fn as_text(&self) -> &str {
        match self {
            Self::Plain(s) => s,
            Self::Markdown { markdown } => markdown,
        }
    }

    /// Append plain text to the underlying content.
    pub fn push_str(&mut self, more: &str) {
        match self {
            Self::Plain(s) => s.push_str(more),
            Self::Markdown { markdown } => markdown.push_str(more),
        }
    }
}

impl From<String> for StringOrMarkdown {
    fn from(s: String) -> Self {
        Self::Plain(s)
    }
}

impl From<&str> for StringOrMarkdown {
    fn from(s: &str) -> Self {
        Self::Plain(s.to_owned())
    }
}

/// Type alias for a JSON object. Used for `_meta`, `structuredContent`, and
/// other `Record<string, unknown>` fields.
pub type JsonObject = serde_json::Map<String, serde_json::Value>;

/// Opaque JSON value (the Rust counterpart to the TypeScript `unknown` type).
pub type AnyValue = serde_json::Value;

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn default_and_from_conversions_produce_plain_variant() {
        assert_eq!(
            StringOrMarkdown::default(),
            StringOrMarkdown::Plain(String::new())
        );
        assert_eq!(StringOrMarkdown::default().as_text(), "");

        let from_str: StringOrMarkdown = "hello".into();
        assert_eq!(from_str, StringOrMarkdown::Plain("hello".to_owned()));
        assert_eq!(from_str.as_text(), "hello");

        let from_string: StringOrMarkdown = String::from("world").into();
        assert_eq!(from_string, StringOrMarkdown::Plain("world".to_owned()));
        assert_eq!(from_string.as_text(), "world");
    }

    #[test]
    fn push_str_and_as_text_preserve_variant() {
        let mut plain = StringOrMarkdown::from("hello");
        plain.push_str(", world");
        assert_eq!(plain, StringOrMarkdown::Plain("hello, world".to_owned()));
        assert_eq!(plain.as_text(), "hello, world");

        let mut md = StringOrMarkdown::Markdown {
            markdown: "**bold**".to_owned(),
        };
        md.push_str(" text");
        assert_eq!(
            md,
            StringOrMarkdown::Markdown {
                markdown: "**bold** text".to_owned(),
            }
        );
        assert_eq!(md.as_text(), "**bold** text");
    }

    #[test]
    fn serde_round_trips_plain_and_markdown_shapes() {
        let plain = StringOrMarkdown::Plain("plain text".to_owned());
        let plain_json = serde_json::to_string(&plain).expect("serialize plain");
        assert_eq!(plain_json, "\"plain text\"");
        let parsed_plain: StringOrMarkdown =
            serde_json::from_str(&plain_json).expect("deserialize plain");
        assert_eq!(parsed_plain, plain);

        let md = StringOrMarkdown::Markdown {
            markdown: "# Heading".to_owned(),
        };
        let md_json = serde_json::to_string(&md).expect("serialize markdown");
        assert_eq!(md_json, "{\"markdown\":\"# Heading\"}");
        let parsed_md: StringOrMarkdown =
            serde_json::from_str(&md_json).expect("deserialize markdown");
        assert_eq!(parsed_md, md);

        assert!(serde_json::from_str::<StringOrMarkdown>("123").is_err());
        assert!(serde_json::from_str::<StringOrMarkdown>("{}").is_err());
    }

    #[test]
    fn root_resource_uri_matches_protocol_constant() {
        assert_eq!(ROOT_RESOURCE_URI, "ahp-root://");
    }
}
