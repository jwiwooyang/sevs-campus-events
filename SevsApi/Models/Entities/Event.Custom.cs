namespace SevsApi.Models.Entities;

// Hand-written half of the scaffolded Event entity: the status names and one small rule.
public partial class Event
{
    public const string Draft = "draft", Published = "published", Cancelled = "cancelled", Completed = "completed";

    public bool CanBeEdited => Status is Draft or Published;
}
